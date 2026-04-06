library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity async_fifo is
    generic (
        ADDR_WIDTH : integer := 3;
        DATA_WIDTH : integer := 128
    );
    port (
        rst    : in  std_logic;

        wr_clk : in  std_logic;
        wr_en  : in  std_logic;
        din    : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
        full   : out std_logic;

        rd_clk : in  std_logic;
        rd_en  : in  std_logic;
        dout   : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        empty  : out std_logic
    );
end entity;

architecture rtl of async_fifo is

    type mem_type is array (0 to 2**ADDR_WIDTH - 1) of std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal mem : mem_type;
    
    attribute ram_style : string;
    attribute ram_style of mem : signal is "block";

    signal wr_ptr_bin, rd_ptr_bin   : unsigned(ADDR_WIDTH downto 0) := (others => '0');
    signal wr_ptr_gray, rd_ptr_gray : unsigned(ADDR_WIDTH downto 0) := (others => '0');

    -- Synchronizers
    signal rd_ptr_sync1, rd_ptr_sync2 : unsigned(ADDR_WIDTH downto 0) := (others => '0');
    signal wr_ptr_sync1, wr_ptr_sync2 : unsigned(ADDR_WIDTH downto 0) := (others => '0');

    -- Attributes to notify Vivado of CDC paths
    attribute ASYNC_REG : string;
    attribute ASYNC_REG of rd_ptr_sync1, rd_ptr_sync2 : signal is "true";
    attribute ASYNC_REG of wr_ptr_sync1, wr_ptr_sync2 : signal is "true";

    signal full_i, empty_i : std_logic;

begin

    -- Write into FIFo
    process(wr_clk, rst)
        variable next_wr_bin : unsigned(ADDR_WIDTH downto 0);
    begin
        if rst = '1' then
            wr_ptr_bin  <= (others => '0');
            wr_ptr_gray <= (others => '0');
        elsif rising_edge(wr_clk) then
            if wr_en = '1' and full_i = '0' then
                next_wr_bin := wr_ptr_bin + 1;
                mem(to_integer(wr_ptr_bin(ADDR_WIDTH-1 downto 0))) <= din;
                wr_ptr_bin  <= next_wr_bin;
                wr_ptr_gray <= next_wr_bin xor (next_wr_bin srl 1);
            end if;
        end if;
    end process;

    -- Read from FIFO (FWFT)
    process(rd_clk, rst)
        variable next_rd_bin : unsigned(ADDR_WIDTH downto 0);
    begin
        if rst = '1' then
            rd_ptr_bin  <= (others => '0');
            rd_ptr_gray <= (others => '0');
        elsif rising_edge(rd_clk) then
            if rd_en = '1' and empty_i = '0' then
                next_rd_bin := rd_ptr_bin + 1;
                rd_ptr_bin  <= next_rd_bin;
                rd_ptr_gray <= next_rd_bin xor (next_rd_bin srl 1);
            end if;
        end if;
    end process;

    dout <= mem(to_integer(rd_ptr_bin(ADDR_WIDTH-1 downto 0)));

    process(wr_clk, rst) begin
        if rst = '1' then
            rd_ptr_sync1 <= (others => '0');
            rd_ptr_sync2 <= (others => '0');
        elsif rising_edge(wr_clk) then
            rd_ptr_sync1 <= rd_ptr_gray;
            rd_ptr_sync2 <= rd_ptr_sync1;
        end if;
    end process;

    process(rd_clk, rst) begin
        if rst = '1' then
            wr_ptr_sync1 <= (others => '0');
            wr_ptr_sync2 <= (others => '0');
        elsif rising_edge(rd_clk) then
            wr_ptr_sync1 <= wr_ptr_gray;
            wr_ptr_sync2 <= wr_ptr_sync1;
        end if;
    end process;

    -- FULL / EMPTY FLAG GENERATION
    empty_i <= '1' when (rd_ptr_gray = wr_ptr_sync2) else '0';

    full_i  <= '1' when (wr_ptr_gray(ADDR_WIDTH) /= rd_ptr_sync2(ADDR_WIDTH)) and
                       (wr_ptr_gray(ADDR_WIDTH-1) /= rd_ptr_sync2(ADDR_WIDTH-1)) and
                       (wr_ptr_gray(ADDR_WIDTH-2 downto 0) = rd_ptr_sync2(ADDR_WIDTH-2 downto 0))
               else '0';

    full  <= full_i;
    empty <= empty_i;

end architecture;