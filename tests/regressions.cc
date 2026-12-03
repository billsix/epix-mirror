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
#include <cstdio>
#include <exception>
#include <fstream>
#include <iostream>
#include <iterator>
#include <stdexcept>
#include <string>
#include <vector>

#include <unistd.h>

#include "frac.h"
#include "affine.h"
#include "pairs.h"
#include "Complex.h"
#include "functions.h"
#include "interval.h"
#include "curves.h"
#include "picture.h"
#include "state.h"
#include "triples.h"
#include "axis.h"
#include "enums.h"
#include "length.h"
#include "path_data.h"
#include "spline.h"
#include "path.h"
#include "data_file.h"
#include "data_bins.h"

namespace ePiX {
// Defined in src/axis.cc; see thousands_separators below.
std::string __epix_coord_as_double(double x,
                                   unsigned int digits,
                                   unsigned int base);
}  // namespace ePiX
#include "circle.h"
#include "segment.h"
#include "intersections.h"
#include "sphere.h"
#include "screen.h"
#include "surface.h"
#include "domain.h"
#include "Color.h"
#include "plots.h"
#include "arrow_data.h"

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

// The eepic text of a figure one inch a side, on the unit square unless corners
// are given: reset the library's state, run `draw` between begin() and
// print_eepic(), read it back.
std::string eepic_of(void (*draw)(),
                     const ePiX::P& lower_left = ePiX::P(0, 0),
                     const ePiX::P& upper_right = ePiX::P(1, 1)) {
  char path[]{"/tmp/epix-regression-XXXXXX"};
  const int descriptor{mkstemp(path)};
  if (descriptor == -1) throw std::runtime_error{"no scratch file"};
  close(descriptor);
  ePiX::reset_state();
  ePiX::picture(lower_left, upper_right, "1x1in");
  ePiX::begin();
  draw();
  ePiX::print_eepic(path);
  std::ifstream file{path};
  const std::string text{std::istreambuf_iterator<char>{file},
                         std::istreambuf_iterator<char>{}};
  std::remove(path);
  return text;
}

// How many times `piece` occurs in `text`.
int count_of(const std::string& text, const std::string& piece) {
  int count{0};
  for (std::string::size_type at{text.find(piece)}; at != std::string::npos;
       at = text.find(piece, at + piece.size())) {
    ++count;
  }
  return count;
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

// An affine map composed with its inverse is the identity, translation
// included.
void affine_invert() {
  using ePiX::affine;
  using ePiX::pair;
  const affine map{pair(2, 1), pair(1, 3), pair(5, 7)};
  affine inverse{map};
  inverse.invert();
  const pair start{0.25, -1.5};
  const pair back{inverse(map(start))};
  check(std::fabs(back.x1() - start.x1()) < 1e-12 &&
            std::fabs(back.x2() - start.x2()) < 1e-12,
        "inverse(map(p)) is p for a map that moves the origin");
}

// sinh(a + ib) = sinh(a) cos(b) + i cosh(a) sin(b); tanh, coth and csch follow.
void complex_sinh() {
  using ePiX::Complex;
  const Complex value{ePiX::SinhC(Complex(1, 0))};
  check(std::fabs(value.re() - std::sinh(1.0)) < 1e-12 &&
            std::fabs(value.im()) < 1e-12,
        "SinhC(1) is sinh(1)");
  check(std::fabs(ePiX::TanhC(Complex(1, 0)).re() - std::tanh(1.0)) < 1e-12,
        "TanhC(1) is tanh(1)");
}

// acsch is odd and defined for every nonzero argument: acsch(x) = asinh(1/x).
void acsch_negative() {
  check(std::fabs(ePiX::acsch(-2.0) - std::asinh(-0.5)) < 1e-12,
        "acsch(-2) is asinh(-1/2)");
  check(std::fabs(ePiX::acsch(2.0) - std::asinh(0.5)) < 1e-12,
        "acsch(2) is asinh(1/2)");
}

// An intersection takes each endpoint, and whether it is included, from the
// interval that supplies it; a string's right bracket is read where it stands.
void interval_endpoints() {
  using ePiX::interval;
  const interval inner{interval("[0,2]") * interval("(-5,3)")};
  check(inner == interval("[0,2]"), "[0,2] * (-5,3) is [0,2]");
  const interval shared{interval("[0,2]") * interval("(0,2)")};
  check(shared == interval("(0,2)"), "[0,2] * (0,2) is (0,2)");
  check(!interval("[0,2)").contains(2.0), "[0,2) does not contain 2");
  check(interval("(0,2]").contains(2.0), "(0,2] contains 2");
  check(!interval("[0, 2 )").contains(2.0), "[0, 2 ) does not contain 2");
}

// A log grid draws its top edge once and its right edge once.
void log_grid_edges() {
  const std::string eepic{eepic_of([] { ePiX::log_grid(1, 1, 10, 10); })};
  check(count_of(eepic, "\\path(0,1)(1,1)") == 1, "the top edge is drawn once");
  check(count_of(eepic, "\\path(1,0)(1,1)") == 1,
        "the right edge is drawn once");
}

// Log-axis labels go at the integers the axis covers: one integer gives one
// label, at that integer.
void log_axis_label_count() {
  const std::string one{eepic_of([] {
    ePiX::h_axis_log_labels(ePiX::P(-0.5, 0.5),
                            ePiX::P(0.5, 0.5),
                            ePiX::P(0, 0),
                            ePiX::epix_label_posn::c,
                            10);
  })};
  check(count_of(one, "\\put(") == 1, "one integer in range gives one label");
  check(count_of(one, "\\put(0,0.5)") == 1, "the label is at that integer");
  check(count_of(one, "nan") == 0, "no label is placed at NaN");
  const std::string none{eepic_of([] {
    ePiX::v_axis_log_labels(ePiX::P(0.5, 0.2),
                            ePiX::P(0.5, 0.8),
                            ePiX::P(0, 0),
                            ePiX::epix_label_posn::c,
                            10);
  })};
  check(count_of(none, "\\put(") == 0, "no integer in range gives no label");
}

// A size string with no unit is in points, as a single length without one is.
void size_without_units() {
  ePiX::length width{0.0};
  ePiX::length height{0.0};
  ePiX::get_lengths("4x6", width, height);
  check(width == ePiX::length("4pt"), "the width of \"4x6\" is 4pt");
  check(height == ePiX::length("6pt"), "the height of \"4x6\" is 6pt");
}

// A path gives back the points it was built from, however it was built, and an
// empty vector makes an empty path.
void path_points() {
  using ePiX::P;
  const std::vector<P> corners{P(0, 0), P(1, 0), P(1, 1)};
  const std::vector<P> from_vector{
      ePiX::path_data(corners, false, false).data()};
  check(from_vector.size() == 3 && from_vector.front() == P(0, 0),
        "a path built from three points has those three, the first included");
  ePiX::path_data appended;
  appended.pt(P(0, 0)).pt(P(1, 0));
  check(appended.data().size() == 2, "a path built by pt() twice has two");
  check(ePiX::path_data(std::vector<P>{}, false, false).data().empty(),
        "a path built from no points is empty");
}

// A natural spline has zero second derivative at both ends: through two points
// it is the segment between them, and through a symmetric set it is symmetric.
// Fewer than two points make an empty curve.
void natural_spline() {
  using ePiX::P;
  const std::vector<P> segment{
      ePiX::n_spline({P(0, 0), P(1, 2)}).data(2).data()};
  check(segment.size() == 3 && std::fabs(segment.at(1).x2() - 1.0) < 1e-12,
        "through (0,0) and (1,2) the midpoint is (0.5,1)");
  const std::vector<P> arch{
      ePiX::n_spline({P(0, 0), P(1, 1), P(2, 0)}).data(2).data()};
  check(
      arch.size() == 6 && std::fabs(arch.at(1).x2() - arch.at(4).x2()) < 1e-12,
      "through (0,0), (1,1), (2,0) the heights at 0.5 and 1.5 agree");
  check(ePiX::n_spline({P(0, 0)}).data(2).data().empty(),
        "one point makes an empty curve");
  check(ePiX::n_spline(std::vector<P>{}).data(2).data().empty(),
        "no points make an empty curve");
  check(ePiX::n_spline({P(0, 0), P(1, 2)}).data(0).data().empty(),
        "zero points per segment make an empty curve");
}

// A data file reads a delimiter of any length, takes column 0 as a bad index
// rather than a crash, and a missing file is an empty data set that every
// operation accepts.
void data_file_edges() {
  char path[]{"/tmp/epix-regression-XXXXXX"};
  const int descriptor{mkstemp(path)};
  if (descriptor == -1) throw std::runtime_error{"no scratch file"};
  close(descriptor);
  std::ofstream{path} << "1::2\n3::4\n5::6\n";
  ePiX::data_file rows{path, "::", "%"};
  std::remove(path);
  check(rows.column(2) == std::vector<double>{2, 4, 6},
        "with the delimiter \"::\" the second column is 2, 4, 6");
  rows.prune(2.0, 10.0, 1);
  check(rows.column(1) == std::vector<double>{3, 5},
        "pruning column 1 to [2,10] keeps the rows 3 and 5");
  check(rows.dot(0, 1) == 0.0, "a dot product with column 0 is 0");
  check(rows.avg(0) == 0.0, "the mean of column 0 is 0");

  const ePiX::data_file missing{"/nonexistent/epix-regression"};
  check(missing.avg(1) == 0.0, "the mean of a missing file's column is 0");
  check(missing.var(1) == 0.0, "its variance is 0");
  check(missing.column(std::sqrt, 1).size() == 1,
        "a mapped column of it is the one-element error value");
  missing.write(path);
  std::remove(path);
}

// Bins of unit width over a range shorter than one unit are a single bin, and a
// range of zero width holds no bins but still counts what it is given.
void data_bins_edges() {
  const std::string narrow{eepic_of([] {
    ePiX::data_bins bins{0, 0.5, 0};
    bins.read({0.25});
    bins.histogram();
  })};
  check(count_of(narrow, "nan") == 0,
        "unit bins over [0,0.5] draw a histogram without NaN");
  check(count_of(narrow, "\\path(") > 0, "and the histogram has a bar");
  ePiX::data_bins point{1, 1, 1};
  point.read({1.0, 2.0});
  check(point.pop() == 2, "bins over [1,1] count the two data they are given");
}

// A large axis label gets a comma every three digits, counted from the first
// digit: the minus sign of a negative number is not a digit. The formatter is
// called directly (it is defined in axis.cc and declared in no header): a
// figure clips labels at coordinates this large.
void thousands_separators() {
  check(ePiX::__epix_coord_as_double(-123456, 6, 10) == "$-123,456$",
        "-123456 prints as -123,456");
  check(ePiX::__epix_coord_as_double(1234567, 9, 10) == "$1,234,567$",
        "1234567 prints as 1,234,567");
  check(ePiX::__epix_coord_as_double(-999, 6, 10) == "$-999$",
        "-999 prints without a comma");
}

// Two circles meet only if they lie in one plane: parallel planes a distance
// apart give no chord, however the circles overlap when seen from above.
void circles_in_parallel_planes() {
  using ePiX::Circle;
  using ePiX::P;
  const Circle lower{P(0, 0, 0), 1};
  check((lower * Circle(P(0.5, 0, 1), 1)).malformed(),
        "unit circles in the planes z = 0 and z = 1 do not meet");
  check(!(lower * Circle(P(0.5, 0, 0), 1)).malformed(),
        "unit circles in one plane, centers 0.5 apart, do");
}

// A sphere is scaled by a number, a literal included.
void sphere_scale() {
  ePiX::Sphere ball;
  ball.scale(2);
  check(ball.radius() == 2.0, "the unit sphere scaled by 2 has radius 2");
}

// A screen that was never given corners can be copied and assigned.
void screen_copy() {
  const ePiX::screen blank;
  const ePiX::screen copy{blank};
  ePiX::screen assigned{ePiX::P(0, 0), ePiX::P(1, 1)};
  assigned = blank;
  check(true, "copying and assigning a default screen returns");
}

// The unit sphere, for scenery_cull.
ePiX::P ball(double longitude, double latitude) {
  return ePiX::P(std::cos(longitude) * std::cos(latitude),
                 std::sin(longitude) * std::cos(latitude),
                 std::sin(latitude));
}

// scenery::cull() sets what a later draw() without an argument culls.
void scenery_cull() {
  const ePiX::P lower_left{-1.5, -1.5};
  const ePiX::P upper_right{1.5, 1.5};
  const std::string by_setter{eepic_of(
      [] {
        ePiX::scenery globe{ball,
                            ePiX::domain(ePiX::P(0, -1.5),
                                         ePiX::P(6.28, 1.5),
                                         ePiX::mesh(8, 6))};
        globe.cull(1);
        globe.draw();
      },
      lower_left,
      upper_right)};
  const std::string by_argument{eepic_of(
      [] {
        ePiX::scenery{ball,
                      ePiX::domain(ePiX::P(0, -1.5),
                                   ePiX::P(6.28, 1.5),
                                   ePiX::mesh(8, 6))}
            .draw(1);
      },
      lower_left,
      upper_right)};
  const std::string unculled{eepic_of(
      [] {
        ePiX::scenery{ball,
                      ePiX::domain(ePiX::P(0, -1.5),
                                   ePiX::P(6.28, 1.5),
                                   ePiX::mesh(8, 6))}
            .draw();
      },
      lower_left,
      upper_right)};
  check(by_argument != unculled, "culling removes faces of a sphere");
  check(by_setter == by_argument, "cull(1) then draw() is draw(1)");
}

// The deprecated globals x_min ... y_size are the bounding box of the picture
// last set up, as xmin() ... ysize() are.
void deprecated_globals() {
  ePiX::reset_state();
  ePiX::picture(ePiX::P(-2, -1), ePiX::P(3, 7), "1x1in");
  check(ePiX::x_min == -2 && ePiX::x_max == 3 && ePiX::x_size == 5,
        "after picture((-2,-1), (3,7)): x_min, x_max, x_size are -2, 3, 5");
  check(ePiX::y_min == -1 && ePiX::y_max == 7 && ePiX::y_size == 8,
        "and y_min, y_max, y_size are -1, 7, 8");
  ePiX::bounding_box(ePiX::P(0, 0), ePiX::P(1, 2));
  check(ePiX::x_max == 1 && ePiX::y_size == 2,
        "after bounding_box((0,0), (1,2)): x_max is 1 and y_size is 2");
}

// A default-constructed Color owns its own neutral color: it can be made,
// copied and destroyed.
void default_color() {
  const ePiX::Color unset;
  const ePiX::Color copy{unset};
  check(unset.is_unset() && copy.is_unset(), "a default Color is unset");
}

// The diagonal of the unit square, and a constant field, for zero_counts.
ePiX::P diagonal_point(double t) { return ePiX::P(t, t); }
ePiX::P constant_field(double, double) { return ePiX::P(0.1, 0.1); }

// A count of zero asks for nothing: no arrows from a tangent field or a vector
// field, an arrow with no shaft, and at depth 0 a fractal that is its segment.
void zero_counts() {
  const std::string tangents{
      eepic_of([] { ePiX::tan_field(diagonal_point, 0.25, 0.75, 0); })};
  check(count_of(tangents, "\\path(") == 0,
        "a tangent field with zero points draws nothing");
  const std::string field{eepic_of([] {
    ePiX::vector_field(constant_field, ePiX::P(0, 0), ePiX::P(1, 1), 0, 2);
  })};
  check(count_of(field, "\\path(") == 0,
        "a vector field with a zero count draws nothing");
  const ePiX::arrow_data headless{std::vector<ePiX::P>{},
                                  ePiX::P(0, 0),
                                  ePiX::P(1, 1)};
  check(true, "an arrow built from no shaft points is constructed");
  const std::string segment{eepic_of([] {
    const int koch[]{6, 4, 0, 1, -1, 0};
    ePiX::fractal(ePiX::P(0, 0.5), ePiX::P(1, 0.5), 0, koch);
  })};
  check(count_of(segment, "\\path(0,0.5)(1,0.5)") == 1,
        "a fractal of depth 0 is the segment between its ends");
}

// axis::dec() selects decimal labels again after another form was chosen.
void axis_dec() {
  const std::string labels{eepic_of([] {
    ePiX::axis halves{ePiX::P(0, 0.5),
                      ePiX::P(1, 0.5),
                      2,
                      ePiX::P(0, 0),
                      ePiX::epix_label_posn::c};
    halves.frac().dec().draw_labels();
  })};
  check(count_of(labels, "$0.5$") == 1, "the middle label reads 0.5");
  check(count_of(labels, "frac") == 0, "and no label is a fraction");
}

struct Case {
  const char* name;
  void (*run)();
};

const Case kCases[]{
    {"harness", [] { check(true, "a passing check is counted"); }},
    {"frac_signs", frac_signs},
    {"affine_invert", affine_invert},
    {"complex_sinh", complex_sinh},
    {"acsch_negative", acsch_negative},
    {"interval_endpoints", interval_endpoints},
    {"log_grid_edges", log_grid_edges},
    {"log_axis_label_count", log_axis_label_count},
    {"size_without_units", size_without_units},
    {"path_points", path_points},
    {"natural_spline", natural_spline},
    {"data_file_edges", data_file_edges},
    {"data_bins_edges", data_bins_edges},
    {"thousands_separators", thousands_separators},
    {"circles_in_parallel_planes", circles_in_parallel_planes},
    {"sphere_scale", sphere_scale},
    {"screen_copy", screen_copy},
    {"scenery_cull", scenery_cull},
    {"deprecated_globals", deprecated_globals},
    {"default_color", default_color},
    {"zero_counts", zero_counts},
    {"axis_dec", axis_dec},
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
