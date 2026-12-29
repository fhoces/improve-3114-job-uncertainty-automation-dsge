#!/bin/bash
# Build Dynare 6.5's k_order_perturbation MEX for the conda Octave 10.3 (no install, files stay in this folder).
set -e
export OMP_NUM_THREADS=2 OPENBLAS_NUM_THREADS=2 MKL_NUM_THREADS=2
HERE="$(cd "$(dirname "$0")" && pwd)"
D="$HERE/src/dynare-6.5"
# Octave from conda-forge: OCTAVE_PREFIX is the conda environment that holds it (default: an environment named "octave").
OE=${OCTAVE_PREFIX:-$(conda info --base)/envs/octave}; export PATH=$OE/bin:$PATH
# Dynare 6.5 source (free, GPL), unpacked into src/ and checked against its published sha256.
if [ ! -f "$D/meson.build" ]; then
  mkdir -p "$HERE/src"
  curl -fsSL -o "$HERE/src/dynare-6.5.tar.xz" https://www.dynare.org/release/source/dynare-6.5.tar.xz
  echo "56a6f934f5d2ded57206d2f109975324b39586394f4e8ce23b3c72aadcd5cd4a  $HERE/src/dynare-6.5.tar.xz" | shasum -a 256 -c -
  tar -xJf "$HERE/src/dynare-6.5.tar.xz" -C "$HERE/src"
fi
# The Dynare preprocessor, built with Meson and Ninja (needs flex, bison and Boost headers).
if [ ! -x "$HERE/build-prepro/src/dynare-preprocessor" ]; then
  meson setup "$HERE/build-prepro" "$D/preprocessor" && meson compile -C "$HERE/build-prepro" -j 2
fi
CXX=$OE/bin/clang++
CC=$OE/bin/clang
OUT="$HERE/build-mex"; mkdir -p "$OUT/obj"
INC="-I$OE/include/octave-10.3.0/octave/.. -I$OE/include/octave-10.3.0/octave -I$OE/include -I$D/mex/sources -I$D/mex/sources/libkorder -I$D/mex/sources/libkorder/tl -I$D/mex/sources/libkorder/sylv -I$D/mex/sources/libkorder/kord -I$D/mex/sources/libkorder/utils"
DEFS='-DOCTAVE_MEX_FILE -DMEXEXT=".mex" -DMX_HAS_INTERLEAVED_COMPLEX=1 -DOCTAVE_MEX_SOVERSION=1 -DPACKAGE_VERSION="6.5"'
SRCS=$(sed -n "/^korder_src = /,/dynamic_m.cc' ]/p" "$D/meson.build" | grep -o "'mex/[^']*'" | tr -d "'")
OBJS=""
n=0
for s in $SRCS mex/sources/k_order_perturbation/k_order_perturbation.cc; do
  o="$OUT/obj/$(echo $s | tr '/' '_').o"; OBJS="$OBJS $o"
  if [ ! -f "$o" ]; then
    $CXX -std=gnu++20 -O2 -fPIC -stdlib=libc++ $INC -DOCTAVE_MEX_FILE '-DMEXEXT=".mex"' -DMX_HAS_INTERLEAVED_COMPLEX=1 -DOCTAVE_MEX_SOVERSION=1 '-DPACKAGE_VERSION="6.5"' -w -c "$D/$s" -o "$o" &
    n=$((n+1)); if [ $((n % 2)) -eq 0 ]; then wait; fi
  fi
done
wait
for s in octave_interleaved.c octave_mex_soversion.c; do
  $CC -O2 -fPIC $INC -DOCTAVE_MEX_FILE -DMX_HAS_INTERLEAVED_COMPLEX=1 -DOCTAVE_MEX_SOVERSION=1 -c "$D/mex/sources/$s" -o "$OUT/obj/$s.o"; OBJS="$OBJS $OUT/obj/$s.o"
done
mkdir -p "$D/mex/octave"
$CXX -bundle -undefined dynamic_lookup -stdlib=libc++ $OBJS -L$OE/lib/octave/10.3.0 -L$OE/lib -loctmex -loctinterp -loctave -llapack -lblas -Wl,-rpath,$OE/lib -Wl,-rpath,$OE/lib/octave/10.3.0 -o "$D/mex/octave/k_order_perturbation.mex"
cp "$HERE/build-prepro/src/dynare-preprocessor" "$D/preprocessor/dynare-preprocessor"
echo BUILT
# mjdgges (Fortran MEX), same flags as Dynare's meson build for Octave
FC=$OE/bin/arm64-apple-darwin20.0.0-gfortran
FO="$OUT/fobj"; mkdir -p "$FO"
FFLAGS="-O2 -fPIC -std=f2018 -cpp -J$FO -I$OE/include/octave-10.3.0/octave -I$OE/include -I$D/mex/sources -DOCTAVE_MEX_FILE -DMX_HAS_INTERLEAVED_COMPLEX=1 -DOCTAVE_MEX_SOVERSION=1"
for s in matlab_mex.F08 blas_lapack.F08; do $FC $FFLAGS -c "$D/mex/sources/$s" -o "$FO/$s.o"; done
$FC $FFLAGS -c "$D/mex/sources/mjdgges/mjdgges.F08" -o "$FO/mjdgges.o"
$FC -bundle -undefined dynamic_lookup "$FO/mjdgges.o" "$FO/matlab_mex.F08.o" "$FO/blas_lapack.F08.o" "$OUT/obj/octave_interleaved.c.o" "$OUT/obj/octave_mex_soversion.c.o" -L$OE/lib/octave/10.3.0 -L$OE/lib -loctmex -loctinterp -loctave -llapack -lblas -Wl,-rpath,$OE/lib -Wl,-rpath,$OE/lib/octave/10.3.0 -o "$D/mex/octave/mjdgges.mex"
echo BUILT_MJDGGES
# Further MEX files used by stoch_simul at orders 1 to 3 and by the k-order simulation (OpenMP left out: serial).
LINK="-L$OE/lib/octave/10.3.0 -L$OE/lib -loctmex -loctinterp -loctave -llapack -lblas -Wl,-rpath,$OE/lib -Wl,-rpath,$OE/lib/octave/10.3.0"
OCTOBJ="$OUT/obj/octave_interleaved.c.o $OUT/obj/octave_mex_soversion.c.o"
cxxmex () { name=$1; shift; objs=""; for s in "$@"; do o="$OUT/obj/x_$(basename $s).o"; $CXX -std=gnu++20 -O2 -fPIC -stdlib=libc++ $INC -DOCTAVE_MEX_FILE '-DMEXEXT=".mex"' -DMX_HAS_INTERLEAVED_COMPLEX=1 -DOCTAVE_MEX_SOVERSION=1 -w -c "$D/$s" -o "$o"; objs="$objs $o"; done; $CXX -bundle -undefined dynamic_lookup -stdlib=libc++ $objs $OCTOBJ $LINK -o "$D/mex/octave/$name.mex"; }
cxxmex num_procs mex/sources/num_procs/num_procs.cc
cxxmex sparse_hessian_times_B_kronecker_C mex/sources/kronecker/sparse_hessian_times_B_kronecker_C.cc
$FC $FFLAGS -DSIZEOF_PTHREAD_T=8 -c "$D/mex/sources/pthread.F08" -o "$FO/pthread.F08.o"
KS=""
for s in pascal sort partitions tensors simulation struct; do $FC $FFLAGS -c "$D/mex/sources/libkordersim/$s.f08" -o "$FO/ks_$s.o"; KS="$KS $FO/ks_$s.o"; done
IFACE="$FO/matlab_mex.F08.o $FO/blas_lapack.F08.o"
fmex () { name=$1; src=$2; extra=$3; o="$FO/m_$name.o"; $FC $FFLAGS -c "$D/$src" -o "$o"; $FC -bundle -undefined dynamic_lookup "$o" $extra $IFACE $OCTOBJ $LINK -o "$D/mex/octave/$name.mex"; }
fmex A_times_B_kronecker_C mex/sources/kronecker/A_times_B_kronecker_C.f08 ""
fmex cycle_reduction mex/sources/cycle_reduction/mexFunction.f08 ""
fmex logarithmic_reduction mex/sources/logarithmic_reduction/mexFunction.f08 ""
fmex disclyap_fast mex/sources/disclyap_fast/disclyap_fast.f08 ""
fmex folded_to_unfolded_dr mex/sources/folded_to_unfolded_dr/mexFunction.f08 "$KS $FO/pthread.F08.o"
fmex k_order_mean mex/sources/k_order_mean/mexFunction.f08 "$KS $FO/pthread.F08.o"
fmex k_order_simul mex/sources/k_order_simul/mexFunction.f08 "$KS $FO/pthread.F08.o"
fmex local_state_space_iteration_3 mex/sources/local_state_space_iterations/local_state_space_iteration_3.f08 "$KS $FO/pthread.F08.o"
echo BUILT_ALL
KOBJ=$(ls $OUT/obj/mex_sources_libkorder_*.o)
$CXX -std=gnu++20 -O2 -fPIC -stdlib=libc++ $INC -DOCTAVE_MEX_FILE '-DMEXEXT=".mex"' -DMX_HAS_INTERLEAVED_COMPLEX=1 -DOCTAVE_MEX_SOVERSION=1 -w -c "$D/mex/sources/gensylv/gensylv.cc" -o "$OUT/obj/x_gensylv.o"
$CXX -bundle -undefined dynamic_lookup -stdlib=libc++ "$OUT/obj/x_gensylv.o" $KOBJ $OCTOBJ $LINK -o "$D/mex/octave/gensylv.mex"
echo BUILT_GENSYLV
