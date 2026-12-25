#!/bin/zsh
set -eu
cd "${0:A:h}"
clang++ -std=c++17 -fobjc-arc -O2 caption.mm -framework AppKit -o caption
./caption
clang++ -std=c++17 -fobjc-arc -O3 film.mm -framework Foundation -framework Metal -o film
