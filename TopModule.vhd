library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use IEEE.MATH_REAL.ALL;

use work.MyPackage.all;

entity TopModule is
    Generic (
        pictureWidth : natural :=256;
        pictureHeight : natural:=256;
        coefWidth : natural:=11
    );
    Port (
        clk 			: in STD_LOGIC;
        
        coef 			: in signed_matrix(1 to 3)(1 to 3)(coefWidth - 1 downto 0);
        inverse_divisor : in unsigned(17 - 1 downto 0);
        threshold 		: in unsigned(11 - 1 downto 0);
        syncIn 			: in STD_LOGIC;
        
        pixelIn 		: in unsigned(8 - 1 downto 0);
        inputRdy 		: in STD_LOGIC;
        
        pixelOut 		: out STD_LOGIC;
        outputRdy 		: out STD_LOGIC
    );
end TopModule;


architecture Behavioral of TopModule is

	signal kernelMatrix 		: unsigned_matrix(1 to 3)(1 to 3)(8-1 downto 0);
	signal kernelInputRdy		: STD_LOGIC;
	signal kernelPixelOut		: unsigned(8-1 downto 0);
	signal kernelbuffWr_En1		: STD_LOGIC;
	signal kernelbuffRd_En1		: STD_LOGIC;
	signal kernelbuffWr_En2		: STD_LOGIC;
	signal kernelbuffRd_En2		: STD_LOGIC;
	signal kernelbuffRd_En2_CPY	: STD_LOGIC;
	signal kernelbuffdout1		: std_logic_vector (8-1 downto 0);
	signal kernelbuffdout2		: std_logic_vector (8-1 downto 0);
	signal kernelbufffull1		: STD_LOGIC;
	signal kernelbufffull2		: STD_LOGIC;
	signal kernelOutRdy			: STD_LOGIC;
	signal reset				: STD_LOGIC:='0';
	signal kernelwidthcounter	: unsigned(integer(ceil(log(real(pictureWidth)) / log(2.0)))-1 downto 0);
	signal kernelheightcounter	: unsigned(integer(ceil(log(real(pictureHeight))/ log(2.0)))-1 downto 0);

	signal sobelMatrix 			: unsigned_matrix(1 to 3)(1 to 3)(8-1 downto 0);
	signal sobelInputRdy		: STD_LOGIC;
	signal sobelOut				: unsigned(11-1 downto 0);
	signal sobelbuffWr_En1		: STD_LOGIC;
	signal sobelbuffRd_En1		: STD_LOGIC;
	signal sobelbuffWr_En2		: STD_LOGIC;
	signal sobelbuffRd_En2		: STD_LOGIC;
	signal sobelbuffdout1		: std_logic_vector (8-1 downto 0);
	signal sobelbuffdout2		: std_logic_vector (8-1 downto 0);
	signal sobelbufffull1		: STD_LOGIC;
	signal sobelbufffull2		: STD_LOGIC;
	signal sobelOutRdy			: STD_LOGIC;
	signal reset2				: STD_LOGIC:='0';
	signal sobelwidthcounter	: unsigned(kernelwidthcounter'left downto 0);
	signal sobelheightcounter	: unsigned(kernelheightcounter'left downto 0);
	
	signal threshold_saved		: unsigned(11 - 1 downto 0);


	
component RAM 
	Generic(
		wordlength : natural := 8 ;
		cellNum	   : natural 
	);
    Port (
        clk		: in STD_LOGIC;
		
        wr_en	: in STD_LOGIC;
        din		: in std_logic_vector(wordlength - 1 downto 0);
		
        rd_en	: in STD_LOGIC;
        dout	: out std_logic_vector(wordlength - 1 downto 0);
		
        reset	: in STD_LOGIC ;
		full	: out STD_LOGIC;
		empty	: out STD_LOGIC
    );
end component;

component KernelConvolver
    generic(
		latency  : natural := 11;
		coefwidth: natural := 11
	);
	port(
		clk				: in STD_LOGIC ;
		
		coef			: in signed_matrix (1 to 3)(1 to 3)(coefwidth -1 downto 0) ;
		inverse_devisor	: in unsigned (17-1 downto 0) ;
		syncIn			: in STD_LOGIC;
		
		pixelIn		 	: in unsigned_matrix (1 to 3)(1 to 3)(8-1 downto 0) ;
		inputRdy		: in STD_LOGIC ;
		
		pixelOut		: out unsigned (8-1 downto 0);	
		outputRdy		: out STD_LOGIC
		);
end component;

component SobelFilter
    Port (
        clk      : in STD_LOGIC;
        syncIn   : in STD_LOGIC;
        pixelIn  : in unsigned_matrix(1 to 3)(1 to 3)(8 - 1 downto 0);
        inputRdy : in STD_LOGIC;
        pixelOut : out unsigned(11 - 1 downto 0);
        outputRdy: out STD_LOGIC
    );
end component;

begin
kernelbuffer1	: RAM
    generic map (
        wordlength => 8, 
        cellNum    => pictureWidth
    )
    port map (
        clk    => clk,
        wr_en  => kernelbuffWr_En1,
        din    => kernelbuffdout2,
        rd_en  => kernelbuffRd_En1,
        dout   => kernelbuffdout1,
        reset  => syncIn or reset,
        full   => kernelbufffull1,
        empty  => open
    );
kernelbuffer2	: RAM
    generic map (
        wordlength => 8, 
        cellNum    => pictureWidth
    )
    port map (
        clk    => clk,  
        wr_en  => kernelbuffWr_En2,
        din    => std_logic_vector(pixelIn),
        rd_en  => kernelbuffRd_En2,
        dout   => kernelbuffdout2,
        reset  => syncIn or reset,
        full   => kernelbufffull2,
        empty  => open
    );
sobelbuffer1: RAM
    generic map (
        wordlength => 8, 
        cellNum    => pictureWidth-2
    )
    port map (
        clk    => clk,  
        wr_en  => sobelbuffWr_En1,  
        din    => sobelbuffdout2,
        rd_en  => sobelbuffRd_En1,  
        dout   => sobelbuffdout1, 
        reset  => syncIn or reset2,  
        full   => sobelbufffull1,
        empty  => open
    );
sobelbuffer2: RAM
    generic map (
        wordlength => 8, 
        cellNum    => pictureWidth-2
    )
    port map (
        clk    => clk,
        wr_en  => sobelbuffWr_En2,
        din    => std_logic_vector(kernelPixelOut),
        rd_en  => sobelbuffRd_En2,
        dout   => sobelbuffdout2,
        reset  => syncIn or reset2,
        full   => sobelbufffull2,
        empty  => open
    );
KernelInst: KernelConvolver
    generic map (
		coefwidth => coefWidth
    )
    port map (
        clk				=> clk,
		
		coef			=> coef,
		inverse_devisor	=> inverse_divisor,
		syncIn			=> syncIn,
		
		pixelIn		 	=> kernelMatrix,
		inputRdy		=> KernelInputRdy,
		
		pixelOut		=> kernelPixelOut,
		outputRdy		=> kernelOutRdy
    );
SobelInst: SobelFilter
    port map (
		clk       => clk,

        syncIn    => syncIn,

        pixelIn   => sobelMatrix,
        inputRdy  => sobelInputRdy,

        pixelOut  => sobelOut,
        outputRdy => sobelOutRdy

    );
---------------------------------
--keep track of height and width
---------------------------------
process(clk)
begin
	if rising_edge (clk) then 
		if syncIn='1' then 
			threshold_saved<=threshold;
			kernelwidthcounter <= to_unsigned(pictureWidth-1,kernelwidthcounter'length);
			kernelheightcounter<= to_unsigned(pictureheight-1,kernelheightcounter'length);
		--end if;
		elsif reset='1' then
			reset<='0';
			kernelwidthcounter <= to_unsigned(pictureWidth-1,kernelwidthcounter'length);
			kernelheightcounter<= to_unsigned(pictureheight-1,kernelheightcounter'length);
		--end if;
		elsif inputRdy = '1' then
			if kernelwidthcounter=pictureWidth-2 and kernelheightcounter=pictureheight-1 then 
				reset<='1';
			end if;
			if  kernelwidthcounter < pictureWidth-1 then
				kernelwidthcounter<=kernelwidthcounter+1;
			else
				kernelwidthcounter<=(others=>'0');
				if kernelheightcounter  < pictureHeight-1 then
					kernelheightcounter <= kernelheightcounter+1;
				else
					kernelheightcounter <= (others=>'0');
				end if;
			end if;
		end if;
	end if;
end process;
---------------------------------
--making kernel matrices
---------------------------------
kernelbuffRd_En1<= '1' when inputRdy='1' and kernelbufffull1='1'else '0';
kernelbuffRd_En2<= '1' when inputRdy='1' and kernelbufffull2='1'else '0';
kernelbuffWr_En2<= '1' when inputRdy='1' else '0';
kernelbuffWr_En1<= '1' when inputRdy='1' and kernelbuffRd_En2='1' else '0';
process(clk)
begin
if rising_edge (clk) then
	if inputRdy='1' then
			kernelMatrix(1)(1) <= kernelMatrix(1)(2);
			kernelMatrix(1)(2) <= kernelMatrix(1)(3);
			kernelMatrix(1)(3) <= unsigned(kernelbuffdout1);
			kernelMatrix(2)(1) <= kernelMatrix(2)(2);
			kernelMatrix(2)(2) <= kernelMatrix(2)(3);
			kernelMatrix(2)(3) <= unsigned(kernelbuffdout2);
			kernelMatrix(3)(1) <= kernelMatrix(3)(2);
			kernelMatrix(3)(2) <= kernelMatrix(3)(3);
			kernelMatrix(3)(3) <= pixelIn;
		if kernelwidthcounter=pictureWidth-1 or kernelwidthcounter=0 or kernelheightcounter=0 or kernelheightcounter=1 then
			kernelInputRdy	<= '0';
		else
			kernelInputRdy	<= '1';
		end if;
	else
		kernelInputRdy	<= '0';
	end if;
end if ;
end process;

process(clk)
begin
    if rising_edge (clk) then
        if syncIn='1' then 
			threshold_saved<=threshold;
			sobelwidthcounter <= to_unsigned(pictureWidth-3,sobelwidthcounter'length);
			sobelheightcounter<= to_unsigned(pictureheight-3,sobelheightcounter'length);
		--end if;
		elsif reset2='1' then
			reset2<='0';
			sobelwidthcounter <= to_unsigned(pictureWidth-3,sobelwidthcounter'length);
			sobelheightcounter<= to_unsigned(pictureheight-3,sobelheightcounter'length);
		--end if;
		elsif kernelOutRdy = '1' then
			if sobelwidthcounter=pictureWidth-4 and sobelheightcounter=pictureheight-3 then 
				reset2<='1';
			end if;
			if  sobelwidthcounter < pictureWidth-3 then
				sobelwidthcounter<=sobelwidthcounter+1;
			else
				sobelwidthcounter<=(others=>'0');
				if sobelheightcounter  < pictureHeight-3 then
					sobelheightcounter <= sobelheightcounter+1;
				else
					sobelheightcounter <= (others=>'0');
				end if;
			end if;
		end if;
    end if;
end process;
---------------------------------
--making kernel matrices
---------------------------------
sobelbuffRd_En1<= '1' when kernelOutRdy='1' and sobelbufffull1='1'else '0';
sobelbuffRd_En2<= '1' when kernelOutRdy='1' and sobelbufffull2='1'else '0';
sobelbuffWr_En2<= '1' when kernelOutRdy='1' else '0';
sobelbuffWr_En1<= '1' when kernelOutRdy='1' and sobelbuffRd_En2='1' else '0';
process(clk)
begin
if rising_edge (clk) then
	outputRdy<=sobelOutRdy;
	if sobelOut<threshold_saved then 
		pixelOut <= '0';
	else 
		pixelOut <= '1';
	end if;
    if kernelOutRdy='1' then
		sobelMatrix(1)(1) <= sobelMatrix(1)(2);
		sobelMatrix(1)(2) <= sobelMatrix(1)(3);
		sobelMatrix(1)(3) <= unsigned(sobelbuffdout1);
		sobelMatrix(2)(1) <= sobelMatrix(2)(2);
		sobelMatrix(2)(2) <= sobelMatrix(2)(3);
		sobelMatrix(2)(3) <= unsigned(sobelbuffdout2);
		sobelMatrix(3)(1) <= sobelMatrix(3)(2);
		sobelMatrix(3)(2) <= sobelMatrix(3)(3);
		sobelMatrix(3)(3) <= kernelPixelOut;
		if sobelwidthcounter=pictureWidth-3 or sobelwidthcounter=0 or sobelheightcounter=0 or sobelheightcounter=1 then
			sobelInputRdy	<= '0';
		else
			sobelInputRdy	<= '1';
		end if;
	else
		sobelInputRdy	<= '0';
    end if;
end if;
end process;
end Behavioral;