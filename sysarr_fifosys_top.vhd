library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity dma_systolic_top is
    generic (
        FIFO_DEPTH : integer := 3;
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
    -- Domain Crossing Reset Signals
    signal mmc_rst_sync : std_logic_vector(2 downto 0) := (others => '1');
    signal mmc_rst_high : std_logic;
    signal mmc_rst_low : std_logic;

    -- Grid Size Sync (Two Domains)
    signal grid_sync_mmc_1, grid_sync_mmc_2 : unsigned(1 downto 0);
    signal grid_sync_axi_1, grid_sync_axi_2 : unsigned(1 downto 0);

    -- FIFO Internal Signals
    signal input_fifo_re, input_fifo_empty : std_logic;
    signal input_fifo_dout : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal output_fifo_we, output_fifo_full : std_logic;
    signal output_fifo_din : std_logic_vector(DATA_WIDTH - 1 downto 0);

    -- AXI Side Counters (Strictly s_axis_clk)
    signal words_to_transfer : unsigned(CNTR_WIDTH - 1 downto 0) := (others => '0');
    signal output_count : unsigned(CNTR_WIDTH - 1 downto 0) := (others => '0');
    signal axi_kernel_size : integer range 0 to 7;

    -- axi internal signals
    signal s_axis_tvalid_int : std_logic;
    signal s_axis_tready_int : std_logic;
    signal s_axis_tlast_int : std_logic;
    signal m_axis_tvalid_int : std_logic;
    signal m_axis_tready_int : std_logic;
    signal m_axis_tlast_int : std_logic;

    -- Attributes for CDC Synchronizers
    attribute ASYNC_REG : string;
    attribute ASYNC_REG of mmc_rst_sync : signal is "true";
begin

    -- CDC: RESETS AND CONFIG
    process (mmc_clk, axi_aresetn) begin
        if axi_aresetn = '0' then
            mmc_rst_sync <= (others => '1');
        elsif rising_edge(mmc_clk) then
            mmc_rst_sync <= mmc_rst_sync(1 downto 0) & '0';
        end if;
    end process;
    mmc_rst_high <= mmc_rst_sync(2);

    -- Sync grid_size to MMC domain
    process (mmc_clk) begin
        if rising_edge(mmc_clk) then
            grid_sync_mmc_1 <= grid_size;
            grid_sync_mmc_2 <= grid_sync_mmc_1;
        end if;
    end process;

    -- Sync grid_size to AXI domain
    process (s_axis_clk) begin
        if rising_edge(s_axis_clk) then
            grid_sync_axi_1 <= grid_size;
            grid_sync_axi_2 <= grid_sync_axi_1;
        end if;
    end process;

    axi_kernel_size <= 3 when grid_sync_axi_2 = "00" else
        4 when grid_sync_axi_2 = "01" else 5;

    -- Datapath
    input_stage_inst : entity work.input_fifo_axi_wrapper
     generic map (   
            FIFO_DEPTH => FIFO_DEPTH 
            )
        port map (
            s_axis_aclk => s_axis_clk, 
            s_axis_aresetn => axi_aresetn,
            s_axis_tdata => s_axis_tdata, 
            s_axis_tkeep => s_axis_tkeep,
            s_axis_tlast => s_axis_tlast, 
            s_axis_tvalid => s_axis_tvalid,
            s_axis_tready => s_axis_tready_int,
            
            consumer_clk => mmc_clk, 
            consumer_re => input_fifo_re,
            consumer_din => input_fifo_dout, 
            fifo_empty => input_fifo_empty
        );

    core_inst : entity work.systolic_array_top
        port map(
            clk => mmc_clk, 
            rst => mmc_rst_high, 
            grid_size => grid_sync_mmc_2,
            input_fifo_re => input_fifo_re, 
            input_fifo_empty => input_fifo_empty,
            input_fifo_din => input_fifo_dout,
            output_fifo_we => output_fifo_we, 
            output_fifo_full => output_fifo_full,
            output_fifo_dout => output_fifo_din
        );

    mmc_rst_low <= (not mmc_rst_high);
    output_stage_inst : entity work.output_fifo_axi_wrapper
        generic map (   
            FIFO_DEPTH => FIFO_DEPTH 
            )
        port map(
            provider_clk => mmc_clk, 
            provider_aresetn => mmc_rst_low,
            provider_data => output_fifo_din, 
            provider_we => output_fifo_we,
            output_fifo_full => output_fifo_full,
            
            m_axis_aclk => s_axis_clk, 
            m_axis_tdata => m_axis_tdata,
            m_axis_tkeep => m_axis_tkeep, 
            m_axis_tvalid => m_axis_tvalid_int,
            m_axis_tready => m_axis_tready
        );

    -- TLAST generation (AXI DOMAIN)
    s_axis_tready <= s_axis_tready_int;
    m_axis_tvalid <= m_axis_tvalid_int;
    m_axis_tlast  <= m_axis_tlast_int;
    
    process (s_axis_clk)
        variable active_in_count : unsigned(CNTR_WIDTH - 1 downto 0) := (others => '0');
    begin
        if rising_edge(s_axis_clk) then
            if axi_aresetn = '0' then
                active_in_count := (others => '0');
                words_to_transfer <= (others => '0');
                output_count <= (others => '0');
            else
                -- Track incoming packet size
                if s_axis_tvalid = '1' and  s_axis_tready_int = '1' then
                    if s_axis_tlast = '1' then
                        words_to_transfer <= active_in_count + 1;
                        active_in_count := (others => '0');
                    else
                        active_in_count := active_in_count + 1;
                    end if;
                end if;
                -- Track outgoing packet progress
                if m_axis_tvalid_int = '1' and m_axis_tready = '1' then
                    if m_axis_tlast_int = '1' then
                        output_count <= (others => '0');
                    else
                        output_count <= output_count + 1;
                    end if;
                end if;
            end if;
        end if;
    end process;

    m_axis_tlast_int <= '1' when (m_axis_tvalid_int = '1') and (words_to_transfer > 0)
        and (output_count = (words_to_transfer - (axi_kernel_size + 1))) else '0';
       

end architecture;