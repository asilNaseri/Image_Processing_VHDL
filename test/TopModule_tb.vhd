library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

use IEEE.NUMERIC_STD.ALL;
use STD.TEXTIO.ALL;
use work.MyPackage.all;

entity TopModule_tb is 
generic( pictureWidth  : natural;
         pictureHeight : natural;
         coefWidth     : natural);
end TopModule_tb;

ARCHITECTURE behavior OF TopModule_tb is

component TopModule is 
generic( pictureWidth  : natural;
         pictureHeight : natural;
		 coefWidth     : natural
);

port( clk             : in std_logic;
      coef            : in signed_matrix(1 to 3)(1 to 3)(coefWidth-1 downto 0); 
	  inverse_divisor : in unsigned(17-1 downto 0);
	  threshold       : in unsigned(11-1 downto 0);
	  syncIn          : in std_logic;
	  pixelIn         : in unsigned(8-1 downto 0);
	  inputRdy        : in std_logic;
	  pixelOut        : out std_logic;
	  outputRdy       : out std_logic);
end component;

constant clk_period    : time := 10 ns;
 
signal clk			   : std_logic;
signal coef			   : signed_matrix(1 to 3)(1 to 3)(coefWidth - 1 downto 0);
signal inverse_divisor : unsigned(17 - 1 downto 0);
signal threshold       : unsigned(11-1 downto 0);
signal syncIn	       : STD_LOGIC;
signal pixelIn         : unsigned(8-1 downto 0);
signal inputRdy		   : STD_LOGIC;
signal pixelOut        : std_logic;
signal outputRdy       : STD_LOGIC;


begin

bbb : TopModule
Generic Map(
		coefWidth		=> coefWidth,
		pictureHeight   => pictureHeight,
		pictureWidth    => pictureWidth
)
Port Map( clk => clk,
          coef => coef,
		  inverse_divisor => inverse_divisor,
		  threshold => threshold,
		  syncIn => syncIn,
		  pixelIn => pixelIn,
		  inputRdy => inputRdy,
		  pixelOut => pixelOut,
		  outputRdy => outputRdy
);
		  
clk_gen :process
begin		  
	clk <= '0';		  
	wait for clk_period/2;
	clk <= '1';
	wait for clk_period/2;
end process;

process
	file input_file 	: text open read_mode is "../test/input_data.txt";
	variable dataLine 	: line;
	variable data	 	: integer;
begin
wait for 100 * clk_period;

while not endfile(input_file) loop
      readline(input_file, dataLine);
	  read(dataLine, data);
	  syncIn			<= to_unsigned(data, 1)(0) after clk_period/8;
	  
	  read(dataLine, data);
	  inverse_divisor	<= to_unsigned(data, inverse_divisor'length) after clk_period/8;
	  
	  read(dataLine, data);
	  threshold         <= to_unsigned(data, threshold'length) after clk_period/8;
	  
	  for i in coef'range loop
      	for j in coef(i)'range loop
      		read(dataLine, data);
      		coef(i)(j)	<= to_signed(data, coef(i)(j)'length) after clk_period/8;
      	end loop;
      end loop;
	  
	  read(dataLine, data);
	  inputRdy <= to_unsigned(data, 1)(0) after clk_period/8;
	  
	  read(dataLine, data);
	  pixelIn <= to_unsigned(data,pixelIn'length) after clk_period/8;
	  
	  wait for clk_period;
end loop;
wait;
end process;

process(clk)

file output_file 	: text open write_mode is "../test/output_data.txt";
variable dataLine 	: line;
begin

if rising_edge(clk) then 
   	if outputRdy='1' then
   		write(dataline, pixelOut);
   		writeline(output_file,dataline);
end if; 
end if;
end	 process;
end behavior;