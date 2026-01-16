library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity output_fifo_axi_wrapper is
    generic (
        FIFO_DEPTH : integer := 4; 
        DATA_WIDTH : integer := 128
    );
    port (
        array_clk         : in  std_logic;
        array_aresetn     : in  std_logic;
        array_data_in     : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        array_write_en    : in  std_logic;
        array_fifo_full   : out std_logic;

        m_axis_aclk       : in  std_logic;
        m_axis_tdata      : out std_logic_vector(DATA_WIDTH-1 downto 0);
        m_axis_tvalid     : out std_logic;
        m_axis_tready     : in  std_logic
    );
end entity;

architecture rtl of output_fifo_axi_wrapper is

    signal fifo_empty : std_logic;
    signal fifo_rst   : std_logic;
    signal fifo_rden  : std_logic;

begin

    fifo_rst <= not array_aresetn;

    m_axis_tvalid <= not fifo_empty;
    fifo_rden <= (not fifo_empty) and m_axis_tready;

    data_buffer_inst : entity work.async_fifo
    generic map (
        ADDR_WIDTH => FIFO_DEPTH,
	DATA_WIDTH => DATA_WIDTH
    )
    port map (
        rst    => fifo_rst,
        
        wr_clk => array_clk,
        wr_en  => array_write_en,
        din    => array_data_in,
        full   => array_fifo_full,
        
        rd_clk => m_axis_aclk,
        rd_en  => fifo_rden,
        dout   => m_axis_tdata,
        empty  => fifo_empty
    );


end architecture;