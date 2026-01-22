library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity output_fifo_axi_wrapper is
    generic (
        FIFO_DEPTH : integer := 4; 
        DATA_WIDTH : integer := 128;
        WORDS_PER_PACKET : integer := 4 
    );
    port (
        
        array_clk         : in  std_logic;
        array_aresetn     : in  std_logic;
        array_data_in     : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        array_write_en    : in  std_logic;
        array_fifo_full   : out std_logic;
        
        m_axis_aclk       : in  std_logic;
        m_axis_tdata      : out std_logic_vector(DATA_WIDTH-1 downto 0);
        m_axis_tkeep      : out std_logic_vector((DATA_WIDTH/8)-1 downto 0);
        m_axis_tlast      : out std_logic;
        m_axis_tvalid     : out std_logic;
        m_axis_tready     : in  std_logic
    );
end entity;

architecture rtl of output_fifo_axi_wrapper is

    signal fifo_empty   : std_logic;
    signal fifo_rden    : std_logic;
    signal fifo_rst     : std_logic;
    
    signal words_sent_reg : unsigned(15 downto 0) := (others => '0');
    signal tlast_int      : std_logic;

begin

    fifo_rst  <= not array_aresetn;
    fifo_rden <= (not fifo_empty) and m_axis_tready;

    m_axis_tkeep  <= (others => '1');
    m_axis_tvalid <= not fifo_empty;
    
    -- word per packet counter to assert the TLAST
    process(m_axis_aclk)
    begin
        if rising_edge(m_axis_aclk) then
            if array_aresetn = '0' then
                words_sent_reg <= (others => '0');
            else
                if (fifo_empty = '0' and m_axis_tready = '1') then
                    if words_sent_reg = to_unsigned(WORDS_PER_PACKET - 1, 4) then
                        words_sent_reg <= (others => '0');
                    else
                        words_sent_reg <= words_sent_reg + 1;
                    end if;
                end if;
            end if;
        end if;
    end process;

    m_axis_tlast <= '1' when (words_sent_reg = to_unsigned(WORDS_PER_PACKET - 1, 4)) else '0';
    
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