// NanoSVG's parser, for builds of the slicing core alone (ORCA_CORE_ONLY). Elsewhere the
// GUI compiles it (slic3r/GUI/BitmapCache.cpp); libslic3r's SVG import uses it either way.
#define NANOSVG_IMPLEMENTATION
#include "nanosvg/nanosvg.h"
