
clc;
close all;
clear all;

%% Generic and Constants

pictureWidth = 256;
pictureHeight = 256;
coefWidth = 8;


%% Input Generation


Rectangle_IMG = imread('Rectangle.png');
Bike_IMG = imread('Bike.png');
EyeTest_IMG = imread('EyeTest.png');
Moon_IMG = imread('Moon.png');
imgs   = {Moon_IMG, Bike_IMG, EyeTest_IMG};

threshold = 0;
kernel_Noise =  [1 1 1;1 1 1; 1 1 1];
inv_div = round(2^16 / sum(kernel_Noise(:)));

inputFile = fopen('input_data.txt', 'w');
fprintf(inputFile, [repmat('%-10d\t', 1, 1 + 1 + 9 + 1 + 1 + 1) '\n'], zeros(1 + 1 + 9 + 1 + 1 + 1, 100));
for i = 1:3
    pixels = imgs{i}(:);
    fprintf(inputFile, [repmat('%-10d\t', 1, 1 + 1 + 9 + 1 + 1 + 1) '\n'], [1; inv_div;threshold; reshape(kernel_Noise, 9, 1); zeros(1 + 1, 1)]);
    for j = 1 : 65536
        fprintf(inputFile, [repmat('%-10d\t', 1, 1 + 1 + 9 + 1 + 1 + 1) '\n'], [zeros(1 + 1 + 1 + 9, 1); 1 ; pixels(j)]);
    end
    fprintf(inputFile, [repmat('%-10d\t', 1, 1 + 1 + 9 + 1 + 1 + 1) '\n'], zeros(1 + 1 + 9 + 1 + 1 + 1, 50));
end
fprintf(inputFile, [repmat('%-10d\t', 1, 1 + 1 + 9 + 1 + 1 + 1) '\n'], zeros(1 + 1 + 9 + 1 + 1 + 1, 100));
fclose(inputFile);


%% Ouput Generation

% Convert to int16 to prevent overflow
Bike_IMG_int = int16(Bike_IMG);             
kernel_Noise_int = int16(kernel_Noise);     

% Integer convolution result (still int32/int16)
Noise_filtered_img = conv2(Bike_IMG_int, kernel_Noise_int, 'valid');

% Scale with fixed-point approximation
Noise_filtered_img = int32(Noise_filtered_img) * int32(inv_div);

% Simulate right shift to divide by 2^16 (fixed-point normalization)
Noise_filtered_img = bitshift(Noise_filtered_img, -16);   % Equivalent to floor(val / 2^16)

% Clip values and cast back to uint8 for image display
Noise_filtered_img = uint8(min(max(Noise_filtered_img, 0), 255));



 figure;
 subplot(1,2,1); imshow(Moon_IMG); title('Original');
subplot(1,2,2); imshow(Noise_filtered_img); title('Filtered');

Gx = [-1 0 1; -2 0 2; -1 0 1];  
Gy = [-1 -2 -1; 0 0 0; 1 2 1];  

Ix = conv2(double(Noise_filtered_img), Gx, 'valid');
Iy = conv2(double(Noise_filtered_img), Gy, 'valid');

G = abs(Ix) + abs(Iy);
OutPut_Matlab= G > threshold;
OutPut_Matlab = OutPut_Matlab * 255;

 figure;
 subplot(2,2,1); imshow(Bike_IMG); title('Original');
 subplot(2,2,2); imshow(Noise_filtered_img); title('Filtered');
 subplot(2,2,3); imshow(uint8(G), []); title('Edge detected');
 subplot(2,2,4); imshow(OutPut_Matlab);title('edge detected after threshold');

%% Simulation

appendText = [' -GpictureWidth=' num2str(pictureWidth) ' -GpictureHeight=' num2str(pictureHeight) ' -GcoefWidth=' num2str(coefWidth) ];
fid = fopen('..\tcl\TopModule.tcl', 'r');
lines = {};
while ~feof(fid)
    line = fgetl(fid);
    if contains(line, 'vsim') 
        line = [line, appendText];
    end
    lines{end+1} = line; 
end
fclose(fid);

fid = fopen('run.tcl', 'w');
fprintf(fid, '%s\n', lines{:});
fclose(fid);

!start vsim -do run.tcl

%% Output Validation
outputFile = fopen('output_data.txt', 'r');
dataOutVhdl = fscanf(outputFile, '%d');
fclose(outputFile);

error = dataOutVhdl ~= OutPut_Matlab(:);

plot(error)
title('Error')

if sum(error) == 0
    disp("No Error Occurred")
else
    disp("Error Occurred")
end
