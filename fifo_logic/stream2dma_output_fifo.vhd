library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity output_fifo_axi_wrapper is
    generic (
        FIFO_DEPTH : integer := 4; 
        DATA_WIDTH : integer := 128
    );
    port (
	-- Producer interface (from the systolic array)
        provider_clk       : in  std_logic;
        provider_aresetn   : in  std_logic;
        provider_data      : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        provider_we        : in  std_logic;
        output_fifo_full   : out std_logic;

	-- DMA reads from the output FIFO (master)
        m_axis_aclk       : in  std_logic;
        m_axis_tdata      : out std_logic_vector(DATA_WIDTH-1 downto 0);
	    m_axis_tkeep      : out std_logic_vector((DATA_WIDTH/8)-1 downto 0); 
        m_axis_tvalid     : out std_logic;
        m_axis_tready     : in  std_logic
    );
end entity;

architecture rtl of output_fifo_axi_wrapper is

    signal fifo_empty : std_logic;
    signal fifo_rden  : std_logic;
    signal fifo_rst   : std_logic; -- Internal Active-High Reset

begin

    fifo_rst <= not provider_aresetn;

    m_axis_tvalid <= not fifo_empty;
    fifo_rden     <= m_axis_tready and (not fifo_empty);

    m_axis_tkeep <= (others => '1');

    data_buffer_inst : entity work.async_fifo
    generic map (
        ADDR_WIDTH => FIFO_DEPTH,
        DATA_WIDTH => DATA_WIDTH
    )
    port map (
        rst    => fifo_rst, 
               
        wr_clk => provider_clk,
        wr_en  => provider_we,
        din    => provider_data,
        full   => output_fifo_full,
        
        rd_clk => m_axis_aclk,
        rd_en  => fifo_rden,
        dout   => m_axis_tdata,
        empty  => fifo_empty
    );

end architecture;