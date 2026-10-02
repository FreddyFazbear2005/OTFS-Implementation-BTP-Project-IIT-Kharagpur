clc;
clear;
close all;

WORD_LENGTH = 8;
FRACTION_LENGTH = 7;

F = fimath('RoundingMethod','Nearest', 'OverflowAction','Saturate', ...
    'ProductMode','FullPrecision', 'SumMode','FullPrecision');

og_a = 0.9921875;
og_b = 0.69;
a = fi(og_a,1,WORD_LENGTH,FRACTION_LENGTH,F);
b = fi(og_b,1,WORD_LENGTH,FRACTION_LENGTH,F);

c = a * b;
c = fi(c,1,WORD_LENGTH,FRACTION_LENGTH);
% disp(a);
% disp(b);
% disp(c);
% disp(og_a * og_b);
% 
% disp(class(bin(a)));


function digits = to_csd(fi_num)
    fi_num_str = bin(fi_num);
    digits = zeros(1,length(fi_num_str));
    fi_num_str = reverse(fi_num_str);
    fi_num_str(end+1) = fi_num_str(end);
    i = 1;
    carry = 0;    
    digit_index = 1;
    while i < length(fi_num_str)
        if(carry == 0) 
            if(strcmp(fi_num_str(i:i+1),'10'))
                digits(digit_index) = 1;         
                carry = 0;
            elseif(strcmp(fi_num_str(i:i+1),'11'))
                digits(digit_index) = -1;
                carry = 1;
            else
                digits(digit_index) = 0;
                carry = 0;
            end
        else
            if(strcmp(fi_num_str(i:i+1),'01'))
                digits(digit_index) = -1;
                carry = 1;
            elseif(strcmp(fi_num_str(i:i+1),'00'))
                digits(digit_index) = 1;
                carry = 0;
            else
                digits(digit_index) = 0;
                carry = 1;
            end
        end
        i = i + 1;
        digit_index = digit_index + 1;
    end
    digits = flip(digits);
end



function y =  multiply_with_csd(input_number, csd_number,fraction_length,F) 
    length_of_csd_number = length(csd_number);
    integer_length = length_of_csd_number - fraction_length;
    weights = (2 .^ (integer_length-1:-1:-fraction_length)) * input_number;
    weights = fi(weights,1,length_of_csd_number,fraction_length,F);
    for i = 1:length_of_csd_number 
        display(weights(i));
    end
    y = sum(weights .* csd_number);
end

y = multiply_with_csd(a,to_csd(b),FRACTION_LENGTH,F);
y_actual = fi(y,1,WORD_LENGTH,FRACTION_LENGTH,F);
display(y_actual);


FFT_Length = 64;
k = 0:FFT_Length-1;
W = exp(-1j*2*pi*k/FFT_Length);
maxNonZero_real = 0;
maxNonZero_img = 0;




% function val = csd_reconstruct(digits, frac_length)
%     n = length(digits);
%     weights = 2.^((n-1-frac_length):-1:(-frac_length));
%     val = sum(digits .* weights);
% end















for i = 1:length(k)
    fprintf("We are coefficient %d\n",i-1);
    fprintf("The real part is %.4f\n",real(W(i)));
    real_part = fi(real(W(i)),1,WORD_LENGTH,FRACTION_LENGTH,F);
    imaginary_part = fi(imag(W(i)),1,WORD_LENGTH,FRACTION_LENGTH,F);
    fprintf("%d ",to_csd(real_part));
    maxNonZero_real = max([maxNonZero_real,nnz(abs(to_csd(real_part)))]);
    fprintf("\n");
    fprintf("The imag part is %.4f\n",imag(W(i)));
    fprintf("%d ",to_csd(imaginary_part));
    maxNonZero_img = max([maxNonZero_img,nnz(abs(to_csd(imaginary_part)))]);
    fprintf("\n");
end
fprintf("The max number of non-zero elements in real part is %d\n",maxNonZero_real);
fprintf("The max number of non-zero elements in imaginary part is %d\n",maxNonZero_img);







%%
% function show_bits(fi_val)
%     wl = fi_val.WordLength;
%     fl = fi_val.FractionLength;
%     bstr = bin(fi_val);
%     fprintf('bits: %s\n', bstr);
%     for k = 1:wl
%         bitval = str2double(bstr(k));
%         weight = 2^(wl - k - fl);
%         if k == 1
%             fprintf('  bit%2d (sign) = %d, weight = -2^%d = %g\n', ...
%                 wl-k, bitval, wl-1-fl, -bitval*2^(wl-1-fl));
%         else
%             fprintf('  bit%2d = %d, weight = 2^%d = %g\n', ...
%                 wl-k, bitval, weight, bitval*weight);
%         end
%     end
% end
% 
% show_bits(a)