// MD5 for iOS, where OpenSSL isn't built: maps the OpenSSL MD5 calls libslic3r makes
// onto CommonCrypto. On the include path only for iOS builds (libslic3r/CMakeLists.txt).
// The digests are file checksums, not security checks, so CommonCrypto's deprecation
// of MD5 doesn't apply to this use.
#ifndef slic3r_compat_ios_openssl_md5_h_
#define slic3r_compat_ios_openssl_md5_h_

#include <CommonCrypto/CommonDigest.h>
#include <stddef.h>

#define MD5_DIGEST_LENGTH CC_MD5_DIGEST_LENGTH
typedef CC_MD5_CTX MD5_CTX;

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
static inline int MD5_Init(MD5_CTX *ctx) { return CC_MD5_Init(ctx); }
static inline int MD5_Update(MD5_CTX *ctx, const void *data, size_t len) { return CC_MD5_Update(ctx, data, (CC_LONG) len); }
static inline int MD5_Final(unsigned char *md, MD5_CTX *ctx) { return CC_MD5_Final(md, ctx); }
#pragma clang diagnostic pop

#endif // slic3r_compat_ios_openssl_md5_h_
