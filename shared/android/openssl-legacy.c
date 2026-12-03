#include <openssl/core.h>
#include <openssl/core_dispatch.h>
#include <openssl/core_names.h>
#include <openssl/crypto.h>
#include <openssl/evp.h>
#include <openssl/md4.h>
#include <openssl/params.h>
#include <openssl/provider.h>
#include <openssl/rc4.h>

#include <android/log.h>
#include <string.h>

#define ARGUS_LOG(...) __android_log_print(ANDROID_LOG_INFO, "ArgusOpenSSL", __VA_ARGS__)

static void *md4_newctx(void *provctx)
{
	(void) provctx;
	return OPENSSL_zalloc(sizeof(MD4_CTX));
}

static void md4_freectx(void *ctx)
{
	OPENSSL_clear_free(ctx, sizeof(MD4_CTX));
}

static int md4_init(void *ctx, const OSSL_PARAM params[])
{
	(void) params;
	return MD4_Init(ctx);
}

static int md4_update(void *ctx, const unsigned char *data, size_t len)
{
	return MD4_Update(ctx, data, len);
}

static int md4_final(void *ctx, unsigned char *out, size_t *outl, size_t outsz)
{
	if (outsz < MD4_DIGEST_LENGTH) {
		return 0;
	}
	if (!MD4_Final(out, ctx)) {
		return 0;
	}
	*outl = MD4_DIGEST_LENGTH;
	return 1;
}

static const OSSL_PARAM md4_known_params[] = {
	OSSL_PARAM_size_t(OSSL_DIGEST_PARAM_BLOCK_SIZE, NULL),
	OSSL_PARAM_size_t(OSSL_DIGEST_PARAM_SIZE, NULL),
	OSSL_PARAM_END
};

static const OSSL_PARAM *md4_gettable_params(void *provctx)
{
	(void) provctx;
	return md4_known_params;
}

static int md4_get_params(OSSL_PARAM params[])
{
	OSSL_PARAM *p;

	p = OSSL_PARAM_locate(params, OSSL_DIGEST_PARAM_BLOCK_SIZE);
	if (p != NULL && !OSSL_PARAM_set_size_t(p, MD4_CBLOCK)) {
		return 0;
	}
	p = OSSL_PARAM_locate(params, OSSL_DIGEST_PARAM_SIZE);
	if (p != NULL && !OSSL_PARAM_set_size_t(p, MD4_DIGEST_LENGTH)) {
		return 0;
	}
	return 1;
}

static const OSSL_DISPATCH md4_functions[] = {
	{ OSSL_FUNC_DIGEST_NEWCTX, (void (*)(void)) md4_newctx },
	{ OSSL_FUNC_DIGEST_FREECTX, (void (*)(void)) md4_freectx },
	{ OSSL_FUNC_DIGEST_INIT, (void (*)(void)) md4_init },
	{ OSSL_FUNC_DIGEST_UPDATE, (void (*)(void)) md4_update },
	{ OSSL_FUNC_DIGEST_FINAL, (void (*)(void)) md4_final },
	{ OSSL_FUNC_DIGEST_GETTABLE_PARAMS, (void (*)(void)) md4_gettable_params },
	{ OSSL_FUNC_DIGEST_GET_PARAMS, (void (*)(void)) md4_get_params },
	{ 0, NULL }
};

typedef struct {
	RC4_KEY ks;
	size_t keylen;
	int ready;
} ArgusRc4;

static void *rc4_newctx(void *provctx)
{
	ArgusRc4 *ctx;

	(void) provctx;
	ctx = OPENSSL_zalloc(sizeof(ArgusRc4));
	if (ctx != NULL) {
		ctx->keylen = 16;
	}
	return ctx;
}

static void rc4_freectx(void *vctx)
{
	OPENSSL_clear_free(vctx, sizeof(ArgusRc4));
}

static int rc4_set_ctx_params(void *vctx, const OSSL_PARAM params[])
{
	ArgusRc4 *ctx = vctx;
	const OSSL_PARAM *p;
	size_t keylen;

	if (params == NULL) {
		return 1;
	}
	p = OSSL_PARAM_locate_const(params, OSSL_CIPHER_PARAM_KEYLEN);
	if (p == NULL) {
		return 1;
	}
	if (!OSSL_PARAM_get_size_t(p, &keylen) || keylen < 1 || keylen > 256) {
		return 0;
	}
	ctx->keylen = keylen;
	return 1;
}

static int rc4_init(void *vctx, const unsigned char *key, size_t keylen,
	const unsigned char *iv, size_t ivlen, const OSSL_PARAM params[])
{
	ArgusRc4 *ctx = vctx;

	(void) iv;
	(void) ivlen;
	if (!rc4_set_ctx_params(ctx, params)) {
		return 0;
	}
	if (key == NULL) {
		return 1;
	}
	if (keylen == 0) {
		keylen = ctx->keylen;
	}
	RC4_set_key(&ctx->ks, (int) keylen, key);
	ctx->ready = 1;
	return 1;
}

static int rc4_update(void *vctx, unsigned char *out, size_t *outl, size_t outsz,
	const unsigned char *in, size_t inl)
{
	ArgusRc4 *ctx = vctx;

	if (!ctx->ready || outsz < inl) {
		return 0;
	}
	RC4(&ctx->ks, inl, in, out);
	*outl = inl;
	return 1;
}

static int rc4_final(void *vctx, unsigned char *out, size_t *outl, size_t outsz)
{
	(void) vctx;
	(void) out;
	(void) outsz;
	*outl = 0;
	return 1;
}

static const OSSL_PARAM rc4_known_params[] = {
	OSSL_PARAM_uint(OSSL_CIPHER_PARAM_MODE, NULL),
	OSSL_PARAM_size_t(OSSL_CIPHER_PARAM_KEYLEN, NULL),
	OSSL_PARAM_size_t(OSSL_CIPHER_PARAM_IVLEN, NULL),
	OSSL_PARAM_size_t(OSSL_CIPHER_PARAM_BLOCK_SIZE, NULL),
	OSSL_PARAM_END
};

static const OSSL_PARAM *rc4_gettable_params(void *provctx)
{
	(void) provctx;
	return rc4_known_params;
}

static int rc4_get_params(OSSL_PARAM params[])
{
	OSSL_PARAM *p;

	p = OSSL_PARAM_locate(params, OSSL_CIPHER_PARAM_MODE);
	if (p != NULL && !OSSL_PARAM_set_uint(p, EVP_CIPH_STREAM_CIPHER)) {
		return 0;
	}
	p = OSSL_PARAM_locate(params, OSSL_CIPHER_PARAM_KEYLEN);
	if (p != NULL && !OSSL_PARAM_set_size_t(p, 16)) {
		return 0;
	}
	p = OSSL_PARAM_locate(params, OSSL_CIPHER_PARAM_IVLEN);
	if (p != NULL && !OSSL_PARAM_set_size_t(p, 0)) {
		return 0;
	}
	p = OSSL_PARAM_locate(params, OSSL_CIPHER_PARAM_BLOCK_SIZE);
	if (p != NULL && !OSSL_PARAM_set_size_t(p, 1)) {
		return 0;
	}
	return 1;
}

static const OSSL_PARAM *rc4_gettable_ctx_params(void *cctx, void *provctx)
{
	(void) cctx;
	(void) provctx;
	return rc4_known_params;
}

static int rc4_get_ctx_params(void *vctx, OSSL_PARAM params[])
{
	ArgusRc4 *ctx = vctx;
	OSSL_PARAM *p;

	p = OSSL_PARAM_locate(params, OSSL_CIPHER_PARAM_KEYLEN);
	if (p != NULL && !OSSL_PARAM_set_size_t(p, ctx->keylen)) {
		return 0;
	}
	p = OSSL_PARAM_locate(params, OSSL_CIPHER_PARAM_IVLEN);
	if (p != NULL && !OSSL_PARAM_set_size_t(p, 0)) {
		return 0;
	}
	return 1;
}

static const OSSL_PARAM rc4_known_settable[] = {
	OSSL_PARAM_size_t(OSSL_CIPHER_PARAM_KEYLEN, NULL),
	OSSL_PARAM_END
};

static const OSSL_PARAM *rc4_settable_ctx_params(void *cctx, void *provctx)
{
	(void) cctx;
	(void) provctx;
	return rc4_known_settable;
}

static const OSSL_DISPATCH rc4_functions[] = {
	{ OSSL_FUNC_CIPHER_NEWCTX, (void (*)(void)) rc4_newctx },
	{ OSSL_FUNC_CIPHER_FREECTX, (void (*)(void)) rc4_freectx },
	{ OSSL_FUNC_CIPHER_ENCRYPT_INIT, (void (*)(void)) rc4_init },
	{ OSSL_FUNC_CIPHER_DECRYPT_INIT, (void (*)(void)) rc4_init },
	{ OSSL_FUNC_CIPHER_UPDATE, (void (*)(void)) rc4_update },
	{ OSSL_FUNC_CIPHER_FINAL, (void (*)(void)) rc4_final },
	{ OSSL_FUNC_CIPHER_GETTABLE_PARAMS, (void (*)(void)) rc4_gettable_params },
	{ OSSL_FUNC_CIPHER_GET_PARAMS, (void (*)(void)) rc4_get_params },
	{ OSSL_FUNC_CIPHER_GETTABLE_CTX_PARAMS, (void (*)(void)) rc4_gettable_ctx_params },
	{ OSSL_FUNC_CIPHER_GET_CTX_PARAMS, (void (*)(void)) rc4_get_ctx_params },
	{ OSSL_FUNC_CIPHER_SETTABLE_CTX_PARAMS, (void (*)(void)) rc4_settable_ctx_params },
	{ OSSL_FUNC_CIPHER_SET_CTX_PARAMS, (void (*)(void)) rc4_set_ctx_params },
	{ 0, NULL }
};

static const OSSL_ALGORITHM argus_digests[] = {
	{ "MD4", "provider=legacy", md4_functions, "MD4" },
	{ NULL, NULL, NULL, NULL }
};

static const OSSL_ALGORITHM argus_ciphers[] = {
	{ "RC4", "provider=legacy", rc4_functions, "RC4" },
	{ NULL, NULL, NULL, NULL }
};

static const OSSL_ALGORITHM *argus_query(void *provctx, int operation, int *no_cache)
{
	(void) provctx;
	*no_cache = 0;
	if (operation == OSSL_OP_DIGEST) {
		return argus_digests;
	}
	if (operation == OSSL_OP_CIPHER) {
		return argus_ciphers;
	}
	return NULL;
}

static void argus_teardown(void *provctx)
{
	(void) provctx;
}

static const OSSL_DISPATCH argus_provider_functions[] = {
	{ OSSL_FUNC_PROVIDER_QUERY_OPERATION, (void (*)(void)) argus_query },
	{ OSSL_FUNC_PROVIDER_TEARDOWN, (void (*)(void)) argus_teardown },
	{ 0, NULL }
};

static int argus_provider_init(const OSSL_CORE_HANDLE *handle,
	const OSSL_DISPATCH *in, const OSSL_DISPATCH **out, void **provctx)
{
	(void) handle;
	(void) in;
	*out = argus_provider_functions;
	*provctx = NULL;
	return 1;
}

__attribute__((constructor))
static void argus_openssl_legacy_load(void)
{
	EVP_MD *md4;
	EVP_CIPHER *rc4;

	if (OSSL_PROVIDER_add_builtin(NULL, "legacy", argus_provider_init) != 1) {
		ARGUS_LOG("add_builtin failed");
		return;
	}
	if (OSSL_PROVIDER_load(NULL, "default") == NULL) {
		ARGUS_LOG("default provider failed");
		return;
	}
	if (OSSL_PROVIDER_load(NULL, "legacy") == NULL) {
		ARGUS_LOG("legacy provider failed");
		return;
	}
	md4 = EVP_MD_fetch(NULL, "MD4", "provider=legacy");
	rc4 = EVP_CIPHER_fetch(NULL, "RC4", "provider=legacy");
	ARGUS_LOG("legacy %s MD4 %s RC4 %s",
		OSSL_PROVIDER_available(NULL, "legacy") == 1 ? "yes" : "no",
		md4 != NULL ? "yes" : "no",
		rc4 != NULL ? "yes" : "no");
	EVP_MD_free(md4);
	EVP_CIPHER_free(rc4);
}
