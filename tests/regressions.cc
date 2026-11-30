// regressions.cc -- one case per bug fixed in libepix: each case states the
// behaviour the fix established and fails if the library loses it. `make test`
// compiles this against the library under test and runs it; the sanitizer gate
// runs it too.
//
// A case is a function that calls check() for each fact it asserts, and a row
// in kCases. A case that throws fails. The cases include the library's own
// headers (include/epix/), not the installed epix.h, because some of the fixed
// code (frac, interval) is not part of the public header.
#include <cmath>
#include <cstdlib>
#include <exception>
#include <iostream>
#include <string>

#include "frac.h"

namespace {

int checks{0};
int failures{0};
const char* current_case{""};

void check(const bool holds, const std::string& what) {
  ++checks;
  if (!holds) {
    ++failures;
    std::cout << "FAIL " << current_case << ": " << what << '\n';
  }
}

// A fraction divided by a negative one keeps its magnitude, comparisons order
// negative fractions below positive ones, and reduce() keeps the sign.
void frac_signs() {
  using ePiX::frac;
  const frac quotient{frac(1, 2) / frac(-1, 3)};
  check(quotient == frac(-3, 2), "1/2 divided by -1/3 is -3/2");
  check(frac(-1, 2) < frac(1, 2), "-1/2 < 1/2");
  check(!(frac(-1, 2) > frac(1, 2)), "-1/2 is not > 1/2");
  check(frac(-1, 2) <= frac(1, 2), "-1/2 <= 1/2");
  check(!(frac(-1, 2) >= frac(1, 2)), "-1/2 is not >= 1/2");
  frac reduced{-2, 4};
  reduced.reduce();
  check(reduced.num() == -1 && reduced.denom() == 2, "-2/4 reduces to -1/2");
}

struct Case {
  const char* name;
  void (*run)();
};

const Case kCases[]{
    {"harness", [] { check(true, "a passing check is counted"); }},
    {"frac_signs", frac_signs},
};

}  // namespace

int main() {
  for (const Case& test : kCases) {
    current_case = test.name;
    try {
      test.run();
    } catch (const std::exception& error) {
      check(false, std::string{"threw "} + error.what());
    } catch (...) {
      check(false, "threw something that is not a std::exception");
    }
  }
  std::cout << "regressions: " << checks << " checks, " << failures
            << " failed\n";
  return failures == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
