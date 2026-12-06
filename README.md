<!---
    LICENSE

    This file is part of libtmpl_tests.

    libtmpl_tests is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    libtmpl_tests is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with libtmpl_tests.  If not, see <https://www.gnu.org/licenses/>.

    AUTHOR
        Ryan Maguire
--->

# libtmpl_tests
Unit and performance tests for libtmpl.

# Dependencies
`libtmpl` has very few dependencies. Namely, a `C` compiler supporting any of
the major standards (`C89`, `C99`, `C11`, `C17`, or `C23`) and a small portion
of the `C` standard library.

These tests, on the other hand, use lots of external libraries to compare
functions with. They also use modern `C` features (like `_Generic`), and
`C++` standard library functions are used as well.
To run every test, you will need:

- `libtmpl`.
- A `C` compiler with the standard library and `C11` support.
- A `C++` compiler with the standard library and `C++17` support.
- GMP (The GNU Multi-Precision Arithmetic Library).
- GSL (The GNU Scientific Library).
- FFTW (The Fastest Fourier Transform in the West).
- `libquadmath` (GNU Quadruple Precision Math Library).
- `libcerf` (Error Function Library)
- `linasm` (Assembly Math Library for `x86-64`).
- Boost Libraries
    - `boost/math/special_functions`
    - `boost/math/tools/polynomial`
    - `boost/integer`
    - `boost/rational`

## Installing the test dependencies on Debian / Ubuntu

```sh
sudo apt install build-essential libgmp-dev libmpfr-dev libgsl-dev \
    libfftw3-dev libcerf-dev libcglm-dev libboost-dev
```

`libquadmath` comes with GCC on x86-64. `linasm` can be assembled from source
after installing `fasm`. Note, `linasm` is only used for performance
comparisons. It is not needed for unit tests.

## Installing the test dependencies on macOS

Use Homebrew:

```sh
brew install gmp mpfr gsl fftw libcerf cglm boost gcc
```

By default, Homebrew include and library paths may not be searched by your
compiler. You'll need to add these manually to you PATH.

## Installing the test dependencies on Windows

Most of the libraries needed for unit tests and performance tests can be
installed using [vcpkg](https://github.com/microsoft/vcpkg). The notable
exceptions are `libquadmath` (used for performance tests with double-double
arithmetic) and `linasm` (used for general performance tests for `libm`
functions). Install using:

```powershell
vcpkg install --triplet x64-windows
```

The libraries are installed to `vcpkg_installed\x64-windows\`.
You'll need to add the `include` and `lib` paths to `MSVC`, and add `bin` to
your `PATH`.

# License
    libtmpl_tests is free software: you can redistribute it and/or modify it
    under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    libtmpl_tests is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with libtmpl_tests.  If not, see <https://www.gnu.org/licenses/>.
