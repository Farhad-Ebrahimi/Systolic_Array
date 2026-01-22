library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity dma_systolic_top is
    generic (
        FIFO_DEPTH : integer := 4;
        DATA_WIDTH : integer := 128
    );
    port (
        axi_clk         : in  std_logic;
        axi_aresetn     : in  std_logic;

        -- DMA to FPGA (input FIFO is slave)
        s_axis_tdata    : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        s_axis_tvalid   : in  std_logic;
        s_axis_tready   : out std_logic;
        s_axis_tlast    : in  std_logic;
        s_axis_tkeep    : in  std_logic_vector(DATA_WIDTH/8 - 1 downto 0);
        
        -- FPGA to DMA (output FIFO is master)
        m_axis_tdata    : out std_logic_vector(DATA_WIDTH-1 downto 0);
        m_axis_tvalid   : out std_logic;
        m_axis_tready   : in  std_logic;
        m_axis_tlast    : out std_logic;
        m_axis_tkeep    : out std_logic_vector(DATA_WIDTH/8 - 1 downto 0);

        array_clk       : in  std_logic
    );
end entity;

architecture rtl of dma_systolic_top is

    -- Internal signals connecting Input FIFO to Array/Output
    signal array_data_out       : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal array_data_out_valid : std_logic;
    signal array_fifo_full      : std_logic;
    
    -- Control signals for the "Logic" stage
    signal logic_read_en        : std_logic;

begin

    ---------------------------------------------------------------------------
    -- 1. INPUT STAGE: AXI Slave -> Input FIFO
    ---------------------------------------------------------------------------
    input_stage_inst : entity work.input_fifo_axi_wrapper
        generic map (
            FIFO_DEPTH => FIFO_DEPTH,
            DATA_WIDTH => DATA_WIDTH
        )
        port map (
            s_axis_aclk      => axi_clk,
            s_axis_aresetn   => axi_aresetn,
            s_axis_tdata     => s_axis_tdata,
            s_axis_tvalid    => s_axis_tvalid,
            s_axis_tready    => s_axis_tready,
            s_axis_tlast     => s_axis_tlast,
            s_axis_tkeep     => s_axis_tkeep,
            
            array_clk        => array_clk,
            array_read_en    => logic_read_en,
            array_data       => array_data_out,
            array_data_valid => array_data_out_valid
        );

    ---------------------------------------------------------------------------
    -- 2. LOGIC STAGE: Your Systolic Array goes here!
    -- Currently configured as a simple "Flow-Through" for testing.
    ---------------------------------------------------------------------------
    -- Logic: We only read from Input if Output FIFO is not full and we have data
    logic_read_en <= array_data_out_valid and (not array_fifo_full);

    -- If you had a systolic array, you would instantiate it here:
    -- my_array : entity work.systolic_array
    -- port map (
    --    clk  => array_clk,
    --    din  => array_data_out,
    --    dout => ...
    -- );

    ---------------------------------------------------------------------------
    -- 3. OUTPUT STAGE: Output FIFO -> AXI Master
    ---------------------------------------------------------------------------
    output_stage_inst : entity work.output_fifo_axi_wrapper
        generic map (
            FIFO_DEPTH => FIFO_DEPTH,
            DATA_WIDTH => DATA_WIDTH
        )
        port map (
            array_clk        => array_clk,
            array_aresetn    => axi_aresetn,
            array_data_in    => array_data_out, -- Directly passing data through
            array_write_en   => logic_read_en,  -- Writing when logic moves data
            array_fifo_full  => array_fifo_full,

            m_axis_aclk      => axi_clk,
            m_axis_tdata     => m_axis_tdata,
            m_axis_tvalid    => m_axis_tvalid,
            m_axis_tready    => m_axis_tready,
            m_axis_tlast     => m_axis_tlast,
            m_axis_tkeep     => m_axis_tkeep
        );

end architecture;