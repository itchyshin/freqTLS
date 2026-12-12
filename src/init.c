// DLL registration for freqTLS.
#include <stddef.h>
#include <R_ext/Rdynload.h>

void R_init_freqTLS(DllInfo *dll)
{
  R_registerRoutines(dll, NULL, NULL, NULL, NULL);
  R_useDynamicSymbols(dll, TRUE);
}
