// regressions.cc -- one case per bug fixed in libepix: each case states the
// behaviour the fix established and fails if the library loses it. `make test`
// compiles this against the library under test and runs it; the sanitizer gate
// runs it too.
//
// A case is a function that calls check() for each fact it asserts, and a row
// in kCases. A case that throws fails.
#include <cmath>
#include <cstdlib>
#include <exception>
#include <iostream>
#include <string>

#include "epix.h"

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

struct Case {
  const char* name;
  void (*run)();
};

const Case kCases[]{
    {"harness", [] { check(true, "a passing check is counted"); }},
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
