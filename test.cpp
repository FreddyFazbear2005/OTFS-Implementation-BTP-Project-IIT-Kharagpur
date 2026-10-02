#include <systemc.h>
using namespace sc_dt;

int sc_main(int argc, char *argv[]) {

  // Q1.7 fixed point: 8-bit word, 1 integer bit, 7 fraction bits
  // sc_fixed<total_width, integer_width, quantization_mode, overflow_mode>
  // SC_RND  = round to nearest  (matches MATLAB's 'RoundingMethod','Nearest')
  // SC_SAT  = saturate on overflow (matches MATLAB's
  // 'OverflowAction','Saturate')

  sc_fixed<8, 1, SC_RND, SC_SAT> a = 0.9921875;
  sc_fixed<8, 1, SC_RND, SC_SAT> b = 0.69;

  // Multiply at full precision first (mirrors MATLAB's
  // ProductMode='FullPrecision')
  sc_fixed<16, 2, SC_RND, SC_SAT> c_full = a * b;

  // Requantize back down to Q1.7 -- the explicit "round back to working format"
  // step
  sc_fixed<8, 1, SC_RND, SC_SAT> c = c_full;

  // Simple addition check too
  sc_fixed<8, 1, SC_RND, SC_SAT> sum = a + b;

  std::cout << "a          = " << a << std::endl;
  std::cout << "b          = " << b << std::endl;
  std::cout << "c_full=a*b = " << c_full << std::endl;
  std::cout << "c (Q1.7)   = " << c << std::endl;
  std::cout << "sum=a+b    = " << sum << std::endl;

  return 0;
}
