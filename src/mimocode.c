/*
 * mimocode - x86_64 CPU feature detector & AVX workload demo
 * Built separately for x86_64-v1 and x86_64-v2+AVX
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <cpuid.h>

#if defined(__AVX__)
#include <immintrin.h>
#endif

#define VERSION "0.1.0"

static void cpuid(unsigned int leaf, unsigned int *eax, unsigned int *ebx,
                  unsigned int *ecx, unsigned int *edx) {
    __get_cpuid(leaf, eax, ebx, ecx, edx);
}

static int has_avx(void) {
    unsigned int eax, ebx, ecx, edx;
    cpuid(1, &eax, &ebx, &ecx, &edx);
    /* bit 28 of ecx = AVX */
    return (ecx & (1 << 28)) != 0;
}

static int has_avx2(void) {
    unsigned int eax, ebx, ecx, edx;
    cpuid(7, &eax, &ebx, &ecx, &edx);
    /* bit 5 of ebx = AVX2 */
    return (ebx & (1 << 5)) != 0;
}

static int has_sse4_2(void) {
    unsigned int eax, ebx, ecx, edx;
    cpuid(1, &eax, &ebx, &ecx, &edx);
    return (ecx & (1 << 20)) != 0;
}

static int has_popcnt(void) {
    unsigned int eax, ebx, ecx, edx;
    cpuid(1, &eax, &ebx, &ecx, &edx);
    return (ecx & (1 << 23)) != 0;
}

static int has_cx16(void) {
    unsigned int eax, ebx, ecx, edx;
    cpuid(1, &eax, &ebx, &ecx, &edx);
    return (ecx & (1 << 13)) != 0;
}

#if defined(__AVX__)
__attribute__((target("avx")))
static void avx_workload(float *a, float *b, float *c, int n) {
    int i;
    for (i = 0; i < n; i += 8) {
        __m256 va = _mm256_loadu_ps(&a[i]);
        __m256 vb = _mm256_loadu_ps(&b[i]);
        __m256 vc = _mm256_add_ps(va, vb);
        _mm256_storeu_ps(&c[i], vc);
    }
}
#else
static void avx_workload(float *a, float *b, float *c, int n) {
    int i;
    for (i = 0; i < n; i++) {
        c[i] = a[i] + b[i];
    }
}
#endif

static void print_build_level(void) {
#if defined(__AVX__)
    printf("  Build arch level : x86-64-v2 + AVX (compiled with -mavx)\n");
#elif defined(__SSE4_2__)
    printf("  Build arch level : x86-64-v2 (SSE4.2)\n");
#elif defined(__SSE2__)
    printf("  Build arch level : x86-64-v1 (SSE2)\n");
#else
    printf("  Build arch level : unknown\n");
#endif
}

static void print_build_march(void) {
#if defined(__x86_64__)
    printf("  __x86_64__       : yes\n");
#endif
#if defined(__AVX__)
    printf("  __AVX__          : yes\n");
#endif
#if defined(__AVX2__)
    printf("  __AVX2__         : yes\n");
#endif
#if defined(__SSE4_2__)
    printf("  __SSE4_2__       : yes\n");
#endif
#if defined(__POPCNT__)
    printf("  __POPCNT__       : yes\n");
#endif
#if defined(__x86_64_v2__)
    printf("  __x86_64_v2__    : yes\n");
#endif
}

int main(int argc, char **argv) {
    printf("mimocode v%s\n", VERSION);
    printf("========================\n");
    print_build_level();
    print_build_march();

    printf("\n--- Runtime CPU features ---\n");
    printf("  SSE4.2           : %s\n", has_sse4_2() ? "yes" : "no");
    printf("  POPCNT           : %s\n", has_popcnt() ? "yes" : "no");
    printf("  CMPXCHG16B       : %s\n", has_cx16()  ? "yes" : "no");
    printf("  AVX              : %s\n", has_avx()   ? "yes" : "no");
    printf("  AVX2             : %s\n", has_avx2()  ? "yes" : "no");

    printf("\n--- AVX workload test ---\n");
    {
        float a[16] = {1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16};
        float b[16] = {16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1};
        float c[16] = {0};
#if defined(__AVX__)
        if (has_avx()) {
            avx_workload(a, b, c, 16);
        } else
#endif
        {
            int i;
            for (i = 0; i < 16; i++) c[i] = a[i] + b[i];
        }
        printf("  Result check     : ");
        int ok = 1;
        for (int i = 0; i < 16; i++) {
            if (c[i] != 17.0f) { ok = 0; break; }
        }
        printf("%s (all elements = 17.0)\n", ok ? "PASS" : "FAIL");
    }

    printf("\n--- System info ---\n");
    {
        unsigned int eax, ebx, ecx, edx;
        char vendor[13] = {0};
        cpuid(0, &eax, (unsigned *)&vendor[0],
                     (unsigned *)&vendor[8],
                     (unsigned *)&vendor[4]);
        printf("  CPU vendor       : %s\n", vendor);
    }

    return 0;
}
