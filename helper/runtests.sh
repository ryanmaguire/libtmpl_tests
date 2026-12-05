################################################################################
#                                   LICENSE                                    #
################################################################################
#   This file is part of libtmpl_tests.                                        #
#                                                                              #
#   libtmpl_tests is free software: you can redistribute it and/or modify      #
#   it under the terms of the GNU General Public License as published by       #
#   the Free Software Foundation, either version 3 of the License, or          #
#   (at your option) any later version.                                        #
#                                                                              #
#   libtmpl_tests is distributed in the hope that it will be useful,           #
#   but WITHOUT ANY WARRANTY; without even the implied warranty of             #
#   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the              #
#   GNU General Public License for more details.                               #
#                                                                              #
#   You should have received a copy of the GNU General Public License          #
#   along with libtmpl_tests.  If not, see <https://www.gnu.org/licenses/>.    #
################################################################################
#   Author:     Ryan Maguire                                                   #
#   Date:       October 21, 2024                                               #
################################################################################

# Runs all tests in a given directory and of a given type.
#   Example Usage:
#       runtests -cc=gcc -cpp=clang++ -type=unit -Wall -Wextra -Wpedantic
#   Arguments:
#       -cc:
#           Any C compiler supporting C99 and C11 extensions. The tests make
#           use of the _Generic keyword and variadic macros, so while the
#           core of libtmpl is C89 compliant (and C99, C11, and C18), the
#           tests are not.
#           The default is -cc=gcc
#       -cpp:
#           Any C++ compiler.
#           The default is -cpp=g++
#       -rustc:
#           Any Rust compiler, used for the *.rs tests.
#           The default is -rustc=rustc
#       -type:
#           The type of tests you wish to run. Options are:
#               -type=unit
#               -type=time
#           The default is unit tests, -type=unit.
#       -lNAME:
#           Extra libraries, linked after the default ones.
#       -noquadmath:
#           Do not link libquadmath and define TMPL_NO_QUADMATH.
#           This is necessary for compilers or architectures that do not
#           support the GNU quadmath library.
#       -nogsl:
#           Do not link GSL, and skip the tests that use it. Required if the
#           GNU Scientific Library is not available.
#       -nogmp:
#           Do not link GMP and define TMPL_NO_GMP.
#       -nompfr:
#           Do not link MPFR and define TMPL_NO_MPFR.
#       -nocerf:
#           Do not link libcerf, and skip the tests that compare against it.
#       -noc23math:
#           Define TMPL_NO_C23_MATH, for tests that use C23 libc functions.
#       -noflto:
#           Do not pass -flto (Solaris cc and NVIDIA's nvcc do not support it).
#       ExtraArgs:
#           Space separated arguments for the C and C++ compilers. For example:
#               -Wall -Wextra -Wpedantic
# All arguments are optional.
runtests() (

    # zsh does not split unquoted variables unless told to. Act like sh there.
    [ -z "${ZSH_VERSION-}" ] || emulate sh

    # Split on the default whitespace only, and never expand * or ? in flags.
    unset IFS
    set -f

    # Use C locale.
    export LC_ALL=C

    # Set default values.
    CC=gcc
    CPP=g++
    RUSTC=rustc
    TYPE=unit
    LTO=-flto
    DEFINES=
    LIBS=
    LIBGSL=-lgsl
    LIBCERF=-lcerf
    LIBGMP=-lgmp
    LIBMPFR=-lmpfr
    LIBQUADMATH=-lquadmath
    RUST_LINKER_FLAGS="-L /usr/local/lib -l tmpl -C linker-plugin-lto"
    RUST_COMPILER_FLAGS="-C opt-level=3 -C lto=on -C target-cpu=native"
    RUST_FLAGS="$RUST_LINKER_FLAGS $RUST_COMPILER_FLAGS"
    C_WARN="-Wall -Wextra -Wmissing-field-initializers"
    C_WARN="$C_WARN -Wfloat-conversion -Wmissing-declarations -Winit-self"
    C_WARN="$C_WARN -Wnull-dereference -Wwrite-strings -Wdouble-promotion"
    CXX_WARN="$C_WARN"
    C_WARN="$C_WARN -Wstrict-prototypes -Wmissing-prototypes"
    C_WARN="$C_WARN -Wold-style-definition"

    # Parse the inputs.
    for arg in "$@"; do
        shift

        case $arg in

            # Skip empty arguments.
            "")
                ;;

            # Select the C compiler.
            -cc=*)
                CC=${arg#*=}
                ;;

            # Select the C++ compiler.
            -cpp=*)
                CPP=${arg#*=}
                ;;

            # Select the rust compiler. This is optional, only a handful of
            # tests use Rust. If a static library was built using link-time
            # optimization, and if the standard rustc compiler is used, then
            # a Clang-like compiler must be used since rustc will not be able
            # to understand the IR code otherwise.
            -rustc=*)
                RUSTC=${arg#*=}
                ;;

            # Select the type of tests to run. Unit tests are default.
            -type=*)
                TYPE=${arg#*=}
                ;;

            # Check for invalid inputs.
            -cc | -cpp | -rustc | -type)
                echo "runtests: $arg needs a value, e.g. $arg=..." >&2
                exit 2
                ;;

            # Some architectures do not support libquadmath, nor do all
            # compilers. The user needs to disable quadmath in this case.
            -noquadmath)
                LIBQUADMATH=
                DEFINES="$DEFINES -DTMPL_NO_QUADMATH"
                ;;

            # Allow tests using the GNU Scientific Library to be disabled.
            -nogsl)
                LIBGSL=
                ;;

            # Same thing for GMP.
            -nogmp)
                LIBGMP=
                DEFINES="$DEFINES -DTMPL_NO_GMP"
                ;;

            # A similar check is needed for MPFR..
            -nompfr)
                LIBMPFR=
                DEFINES="$DEFINES -DTMPL_NO_MPFR"
                ;;

            # Lastly, allow libcerf to be disabled.
            -nocerf)
                LIBCERF=
                ;;

            # Some tests use C23 libc functions and may need to be disabled.
            # glibc 2.41 and above provides the required functions.
            -noc23math)
                DEFINES="$DEFINES -DTMPL_NO_C23_MATH"
                ;;

            # Some compilers (Solaris C compiler, NVIDIA's nvcc) do not support
            # the link-time optimization flag. Remove this if requested.
            -noflto)
                LTO=
                ;;

            # Optional extra libraries. This may be necessary for custom tests.
            -l*)
                LIBS="$LIBS $arg"
                ;;

            # The user may add optional compiler arguments if they want.
            *)
                set -- "$@" "$arg"
                ;;
        esac
    done

    # Create C and C++ flags.
    COMMON_FLAGS="-O2 $LTO -I/usr/local/include $DEFINES"
    C_FLAGS="$COMMON_FLAGS $C_WARN"
    CXX_FLAGS="$COMMON_FLAGS $CXX_WARN"
    LINKER_FLAGS="-L/usr/local/lib $LIBGSL $LIBCERF $LIBGMP $LIBMPFR"
    LINKER_FLAGS="$LINKER_FLAGS $LIBQUADMATH $LIBS -ltmpl -lm"

    # Create a temporary directory for the executable so we can run it.
    BUILD_DIRECTORY=./.runtests.$$
    LOG_DIRECTORY=.
    mkdir "$BUILD_DIRECTORY" || exit 1
    EXE=$BUILD_DIRECTORY/main.out
    LIST=$BUILD_DIRECTORY/list.txt
    BUILD_LOG=$BUILD_DIRECTORY/build.log
    TEST_OUTPUT=$BUILD_DIRECTORY/output.txt
    TEST_ERRORS=$BUILD_DIRECTORY/errors.txt
    NO_COMPILE_LOG=$LOG_DIRECTORY/no_compile.log
    ERROR_MESSAGE_LOG=$LOG_DIRECTORY/error_message.log
    FAIL_LOG=$LOG_DIRECTORY/fail.log

    # Create empty logs.
    : > "$NO_COMPILE_LOG"
    : > "$ERROR_MESSAGE_LOG"
    : > "$FAIL_LOG"

    # Removes the build directory, and any log that is empty.
    cleanup() {
        rm -rf "$BUILD_DIRECTORY"

        for LOG in "$ERROR_MESSAGE_LOG" "$NO_COMPILE_LOG" "$FAIL_LOG"; do
            if [ ! -s "$LOG" ]; then
                rm -f "$LOG"
            fi
        done
    }

    # Clean up on exit.
    trap cleanup EXIT
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 131' QUIT
    trap 'exit 141' PIPE
    trap 'exit 143' TERM

    # Compiles a test and creates the executable.
    build() {
        SRC=$1
        shift

        case $SRC in
            *.c)
                $CC $C_FLAGS "$@" "$SRC" -o "$EXE" $LINKER_FLAGS
                ;;
            *.cpp)
                $CPP $CXX_FLAGS "$@" "$SRC" -o "$EXE" $LINKER_FLAGS
                ;;
            *.rs)
                $RUSTC $RUST_FLAGS "$SRC" -o "$EXE"
                ;;
        esac
    }

    # Executes the test that build() created. Emscripten builds use Node.js.
    execute() {
        case $COMPILER in
            *emcc* | *em++*)
                node "$EXE"
                ;;
            *)
                "$EXE"
                ;;
        esac
    }

    # Runs the current test, prints the result, and logs any failure.
    run() {

        # Select the compiler for the current language.
        case $1 in
            *.c)
                COMPILER=$CC
                ;;
            *.cpp)
                COMPILER=$CPP
                ;;
            *)
                COMPILER=$RUSTC
                ;;
        esac

        STATUS=0

        # Only unit tests print PASS or FAIL. Others print out benchmarks.
        if [ "$TYPE" != unit ]; then
            execute || STATUS=$?

            # Report any errors that occurred while running the executable.
            if [ "$STATUS" -ne 0 ]; then
                printf '    %s (exit status %s)\n' "$1" "$STATUS" \
                    >> "$NO_COMPILE_LOG"
                return 1
            fi

            return 0
        fi

        # Unit test. Save stdout and stderr so a failure can be logged.
        execute > "$TEST_OUTPUT" 2> "$TEST_ERRORS" || STATUS=$?

        # A passing test returns EXIT_SUCCESS and prints PASS.
        if [ "$STATUS" -ne 0 ]; then
            REASON="exit status $STATUS"
        elif [ "$(tr -d '\r' < "$TEST_OUTPUT")" != PASS ]; then
            REASON="Test did not pass."
        else
            echo PASS

            # A passing test should not write to stderr, but show it if it does.
            cat "$TEST_ERRORS" >&2
            return 0
        fi

        # The test failed. Print one line and save the full output.
        printf 'FAIL (%s)\n' "$REASON"
        printf '    %s (%s)\n' "$1" "$REASON" >> "$NO_COMPILE_LOG"

        {
            printf '%s\n' "$1"
            cat "$TEST_OUTPUT" "$TEST_ERRORS"
            echo
        } >> "$FAIL_LOG"

        return 1
    }

    TOTAL=0
    FAILED=0

    # Loop through each file, compile, and run the test.
    for EXT in c cpp rs; do

        # Find all files for the current language and test type.
        find . -type f -name "*${TYPE}_test*.$EXT" | sort > "$LIST"

        # Read in each file that was found, compile, and execute.
        while IFS= read -r FILE <&3; do
            NAME=${FILE##*/}

            # Skip libcerf and GSL tests if those libraries are unavailable.
            case $FILE in
                *libcerf*)
                    [ -n "$LIBCERF" ] || continue
                    ;;
                *gsl*)
                    [ -n "$LIBGSL" ] || continue
                    ;;
            esac

            # Increment the counter.
            TOTAL=$((TOTAL + 1))

            # Compile the file and check for errors.
            if ! build "$FILE" "$@" 2> "$BUILD_LOG"; then
                printf '%s: FAILED TO COMPILE\n' "$NAME"

                # Log the failure.
                printf '    %s (did not compile)\n' "$FILE" >> "$NO_COMPILE_LOG"

                # Collect compiler errors and warnings into a log.
                {
                    printf '%s\n' "$FILE"
                    cat "$BUILD_LOG"
                    echo
                } >> "$ERROR_MESSAGE_LOG"

                # Increment the failure counter.
                FAILED=$((FAILED + 1))
                continue
            fi

            printf '%s: ' "$NAME"

            # Run the executable.
            if ! run "$FILE"; then
                FAILED=$((FAILED + 1))
            fi

            rm -f "$EXE" "${EXE%.out}.wasm"
        done 3< "$LIST"
    done

    printf 'Total number of tests:    %d\n' "$TOTAL"
    printf 'Total number of failures: %d\n' "$FAILED"

    # A typo in -type matches nothing. Treat this as an error.
    if [ "$TOTAL" -eq 0 ]; then
        printf 'runtests: no %s tests found in %s\n' "$TYPE" "$PWD" >&2
        exit 1
    fi

    # Return non-zero if any test failed.
    [ "$FAILED" -eq 0 ]
)
