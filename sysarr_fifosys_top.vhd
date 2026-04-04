library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity dma_systolic_top is
    generic (
        FIFO_DEPTH : integer := 4;
        CNTR_WIDTH : integer := 32;
        DATA_WIDTH : integer := 128
    );
    port (

        axi_aresetn : in std_logic;

        -- DMA writes to the input FIFO (slave)
        s_axis_clk : in std_logic;
        s_axis_tdata : in std_logic_vector(DATA_WIDTH - 1 downto 0);
        s_axis_tkeep : in std_logic_vector(DATA_WIDTH/8 - 1 downto 0);
        s_axis_tvalid : in std_logic;
        s_axis_tready : out std_logic;
        s_axis_tlast : in std_logic;

        -- Matrix Multiplication Core (MMC) clock and control
        mmc_clk : in std_logic;
        grid_size : in unsigned(1 downto 0);

        -- DMA reads from the output FIFO (master)
        m_axis_tdata : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        m_axis_tkeep : out std_logic_vector(DATA_WIDTH/8 - 1 downto 0);
        m_axis_tvalid : out std_logic;
        m_axis_tready : in std_logic;
        m_axis_tlast : out std_logic

    );
end entity;

architecture rtl of dma_systolic_top is

    -- Internal signals for FIFO interfaces
    signal input_fifo_re : std_logic;
    signal input_fifo_dout : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal input_fifo_empty : std_logic;
    signal output_fifo_we : std_logic;
    signal output_fifo_din : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal output_fifo_full : std_logic;

    -- Reset synchronization signals
    signal mmc_rst_sync : std_logic_vector(1 downto 0) := (others => '1');
    signal mmc_rst_high : std_logic;
    signal mmc_aresetn  : std_logic;
       -- Grid size synchronization signals
    signal sync1 : unsigned(1 downto 0);
    signal grid_size_sync : unsigned(1 downto 0);

    -- Counter signals
    signal kernel_size : integer range 0 to 7;
    signal input_count : unsigned(CNTR_WIDTH - 1 downto 0) := (others => '0');
    signal output_count : unsigned(CNTR_WIDTH - 1 downto 0) := (others => '0');
    signal words_to_transfer : unsigned(CNTR_WIDTH - 1 downto 0) := (others => '0');

    -- Internal TLAST for the master side
    signal m_axis_tlast_i : std_logic;
    signal m_axis_tvalid_i : std_logic;
    signal s_axis_tready_i : std_logic;
    
    
    -- Debug attributes for internal signals
--    attribute mark_debug : string;
     
--    attribute mark_debug of input_fifo_re     : signal is "true";
--    attribute mark_debug of input_fifo_dout   : signal is "true";
--    attribute mark_debug of input_fifo_empty  : signal is "true";
--    attribute mark_debug of output_fifo_we    : signal is "true";
--    attribute mark_debug of output_fifo_din   : signal is "true";
--    attribute mark_debug of output_fifo_full  : signal is "true";
--    attribute mark_debug of m_axis_tvalid_i   : signal is "true";
--    attribute mark_debug of m_axis_tlast_i    : signal is "true";
--    attribute mark_debug of kernel_size       : signal is "true";
--    attribute mark_debug of input_count       : signal is "true";
--    attribute mark_debug of output_count      : signal is "true";
--    attribute mark_debug of words_to_transfer : signal is "true";

attribute keep_hierarchy : string;
attribute keep_hierarchy of core_inst : label is "yes";


begin
 
    kernel_size <= 3 when grid_size = "00" else 4 
        when grid_size = "01" else 5;     

    -- Synchronize AXI reset to MMC clock domain
    process (mmc_clk, axi_aresetn)
    begin
        if axi_aresetn = '0' then
            mmc_rst_sync <= (others => '1'); 
        elsif rising_edge(mmc_clk) then
            mmc_rst_sync <= mmc_rst_sync(0) & '0'; 
        end if;
    end process;
    
    -- Synchronize grid_size to MMC clock domain
    process (mmc_clk)
    begin
        if rising_edge(mmc_clk) then
            sync1 <= grid_size;
            grid_size_sync <= sync1;
        end if;
    end process;

    mmc_rst_high <= mmc_rst_sync(1);     -- '1' during reset, '0' during run
    mmc_aresetn  <= not mmc_rst_sync(1); -- '0' during reset, '1' during run

    -- INPUT FIFO STAGE (DMA2FPGA)
    input_stage_inst : entity work.input_fifo_axi_wrapper
        generic map(
            FIFO_DEPTH => 4,
            DATA_WIDTH => 128
        )
        port map(
            s_axis_aclk => s_axis_clk,
            s_axis_aresetn => axi_aresetn,
            s_axis_tdata => s_axis_tdata,
            s_axis_tkeep => s_axis_tkeep,
            s_axis_tlast => s_axis_tlast,
            s_axis_tvalid => s_axis_tvalid,
            s_axis_tready => s_axis_tready_i,

            consumer_clk => mmc_clk,
            consumer_re => input_fifo_re,
            consumer_din => input_fifo_dout,
            fifo_empty => input_fifo_empty
        );
    -- 2. SYSTOLIC ARRAY STAGE
    core_inst : entity work.systolic_array_top
        generic map(
            DATA_WIDTH => 128
        )
        port map(
            -- Global Signals
            clk => mmc_clk,
            rst => mmc_rst_high,
            grid_size => grid_size_sync,
            -- Input FIFO Interface
            input_fifo_re => input_fifo_re,
            input_fifo_empty => input_fifo_empty,
            input_fifo_din => input_fifo_dout,
            -- Output FIFO Interface
            output_fifo_we => output_fifo_we,
            output_fifo_full => output_fifo_full,
            output_fifo_dout => output_fifo_din
        );

    -- 3. OUTPUT FIFO STAGE (FPGA2DMA)
    output_stage_inst : entity work.output_fifo_axi_wrapper
        generic map(
            FIFO_DEPTH => 4,
            DATA_WIDTH => 128
        )
        port map(
            provider_clk => mmc_clk,
            provider_aresetn => mmc_aresetn,
            provider_data => output_fifo_din,
            provider_we => output_fifo_we,
            output_fifo_full => output_fifo_full,

            m_axis_aclk => s_axis_clk,
            m_axis_tdata => m_axis_tdata,
            m_axis_tkeep => m_axis_tkeep,
            m_axis_tvalid => m_axis_tvalid_i,
            m_axis_tready => m_axis_tready
        );

    -- input words counter (DMA2FPGA)
    process (s_axis_clk)
    begin
        if rising_edge(s_axis_clk) then
            if axi_aresetn = '0' then
                input_count <= (others => '0');
                words_to_transfer <= (others => '0');
            else
                if (s_axis_tvalid = '1' and s_axis_tready_i = '1') then
                    if s_axis_tlast = '1' then
                        words_to_transfer <= input_count + 1;
                        input_count <= (others => '0');
                    else
                        input_count <= input_count + 1;
                    end if;
                end if;
            end if;
        end if;
    end process;

    s_axis_tready <= s_axis_tready_i;

    -- output words counter (FPGA2DMA)
    process (s_axis_clk)
    begin
        if rising_edge(s_axis_clk) then
            if axi_aresetn = '0' then
                output_count <= (others => '0');
            else
                if (m_axis_tvalid_i = '1' and m_axis_tready = '1') then
                    if m_axis_tlast_i = '1' then
                        output_count <= (others => '0');
                    else
                        output_count <= output_count + 1;
                    end if;
                end if;
            end if;
        end if;
    end process;

    m_axis_tvalid <= m_axis_tvalid_i;
    m_axis_tlast_i <= '1' when (m_axis_tvalid_i = '1') and (words_to_transfer > 0) 
        and (output_count = (words_to_transfer - (kernel_size + 1))) else '0';
    m_axis_tlast <= m_axis_tlast_i;
end architecture;