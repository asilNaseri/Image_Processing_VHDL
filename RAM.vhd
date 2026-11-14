library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use IEEE.MATH_REAL.ALL;

entity RAM is
  Generic(
    wordlength : natural := 8 ;
    cellNum     : natural 
  );
    Port (
        clk    : in STD_LOGIC;
    
        wr_en  : in STD_LOGIC;
        din    : in std_logic_vector(wordlength - 1 downto 0);
    
        rd_en  : in STD_LOGIC;
        dout  : out std_logic_vector(wordlength - 1 downto 0);
    
        reset  : in STD_LOGIC ;
    full  : out STD_LOGIC;
    empty  : out STD_LOGIC
    );
end RAM;

architecture Behavioral of RAM is

  constant ADDR_WIDTH : natural := integer(ceil(log(real(cellNum)) / log(2.0)));
  
    type mem_type is array (natural range <>) of std_logic_vector;
    signal mem : mem_type(0 to cellNum-1)(wordlength-1 downto 0);
  
    attribute ram_style : string;
    attribute ram_style of mem : signal is "block";  -- Force Xilinx to use BRAM

    -- FIFO Pointers and Status Signals
    signal wr_ptr : unsigned(ADDR_WIDTH-1 downto 0) := (others => '0');  -- Points to next write location
    signal rd_ptr : unsigned(ADDR_WIDTH-1 downto 0) := (others => '0');  -- Points to next read location
    signal count  : unsigned(ADDR_WIDTH downto 0)   := (others => '0');  -- Tracks number of occupied slots
                                                                        -- Needs 1 extra bit to detect full/empty
/*   signal full :STD_LOGIC;
  signal empty:STD_LOGIC; */
  
begin

    -- =============================================
    -- WRITE PROCESS: Handles data insertion
    -- =============================================
    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                wr_ptr <= (others => '0');  -- Reset write pointer to start
            elsif wr_en = '1' then
                -- Write data to current wr_ptr position
                mem(to_integer(wr_ptr)) <= din;
                -- Increment write pointer (wraps around automatically)
        if wr_ptr = cellNum-1 then
        wr_ptr <= (others=>'0');
        else 
                wr_ptr <= wr_ptr + 1;
        end if;
            end if;
        end if;
    end process;

    -- =============================================
    -- READ PROCESS: Handles data extraction
    -- =============================================
    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                rd_ptr <= (others => '0');  -- Reset read pointer to start
                dout <= (others => '0');    -- Clear output on reset
            elsif rd_en = '1' and empty = '0' then
                -- Read data from current rd_ptr position
                dout <= mem(to_integer(rd_ptr));
                -- Increment read pointer (wraps around automatically)
        if rd_ptr = cellNum-1 then
        rd_ptr <= (others=>'0');
        else 
                rd_ptr <= rd_ptr + 1;
        end if;
            end if;
        end if;
    end process;

    -- =============================================
    -- COUNT MANAGEMENT: Tracks FIFO occupancy
    -- =============================================
    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                count <= (others => '0');  -- Clear count on reset
            else
                -- Case 1: Simultaneous read and write (count stays same)
                if (wr_en = '1' ) and (rd_en = '1' and empty = '0') then
                    count <= count;
                
                -- Case 2: Only write operation (increment count)
                elsif wr_en = '1' and full = '0' then
                    count <= count + 1;
                
                -- Case 3: Only read operation (decrement count)
                elsif rd_en = '1' and empty = '0' then
                    count <= count - 1;
                
                -- Case 4: No operation (count unchanged)
                end if;
            end if;
        end if;
    end process;


    -- =============================================
    -- FLAG GENERATION: Full/empty conditions
    -- =============================================
    full   <= '1' when count = cellNum-1 else '0';  -- Full when all slots occupied
    empty  <= '1' when count = 0 else '0';              -- Empty when no data present
  
/*   full_s <=full;
  empty_s<=empty; */

end Behavioral;
