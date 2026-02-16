library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity input_fifo_axi_wrapper is
    generic (
        FIFO_DEPTH : integer := 4; 
        DATA_WIDTH : integer := 128 
    );
    port (
        -- DMA writes to the input FIFO (slave)
        s_axis_aclk      : in  std_logic;
        s_axis_aresetn   : in  std_logic;
        s_axis_tdata     : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        s_axis_tkeep     : in  std_logic_vector((DATA_WIDTH/8)-1 downto 0); 
        s_axis_tlast     : in  std_logic;                                   
        s_axis_tvalid    : in  std_logic;
        s_axis_tready    : out std_logic;
        
        -- Matrix Multiplication Core (MMC) reads from the input FIFO
        mmc_clk        : in  std_logic;
        mmc_rden       : in  std_logic;
        mmc_data       : out std_logic_vector(DATA_WIDTH-1 downto 0);
        mmc_data_valid : out std_logic
    );
end entity;

architecture rtl of input_fifo_axi_wrapper is

    signal fifo_wren  : std_logic;
    signal fifo_full  : std_logic;
    signal fifo_empty : std_logic;
    signal fifo_rst   : std_logic;

begin
    
    fifo_wren     <= s_axis_tvalid;
    s_axis_tready <= not fifo_full;
    
    fifo_rst <= not s_axis_aresetn;
    
    data_buffer_inst : entity work.async_fifo
    generic map (
        ADDR_WIDTH => FIFO_DEPTH,
	DATA_WIDTH => DATA_WIDTH
    )
    port map (
        rst    => fifo_rst,
        
        wr_clk => s_axis_aclk,
        wr_en  => fifo_wren,
        din    => s_axis_tdata,
        full   => fifo_full,
        
        rd_clk => mmc_clk,
        rd_en  => mmc_rden,
        dout   => mmc_data,
        empty  => fifo_empty
    );

    mmc_data_valid <= not fifo_empty;

end architecture;