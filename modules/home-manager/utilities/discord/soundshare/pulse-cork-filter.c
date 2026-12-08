#define _GNU_SOURCE
#include <dlfcn.h>
#include <pthread.h>
#include <pulse/introspect.h>
#include <stdlib.h>

typedef pa_operation *(*get_sink_input_info_fn)(
    pa_context *c, uint32_t idx, pa_sink_input_info_cb_t cb, void *userdata);
typedef pa_operation *(*get_sink_input_info_list_fn)(
    pa_context *c, pa_sink_input_info_cb_t cb, void *userdata);

struct sink_input_proxy {
    pa_sink_input_info_cb_t cb;
    void *userdata;
};

static pthread_once_t init_once = PTHREAD_ONCE_INIT;
static get_sink_input_info_fn real_get_sink_input_info = NULL;
static get_sink_input_info_list_fn real_get_sink_input_info_list = NULL;

static void *resolve_pulse_sym(const char *name) {
    void *sym = dlvsym(RTLD_NEXT, name, "PULSE_0");
    if (!sym) {
        sym = dlsym(RTLD_NEXT, name);
    }
    if (!sym) {
        void *handle = dlopen("libpulse.so.0", RTLD_LAZY | RTLD_NOLOAD);
        if (handle) {
            sym = dlvsym(handle, name, "PULSE_0");
            if (!sym) {
                sym = dlsym(handle, name);
            }
        }
    }
    return sym;
}

static void resolve_syms(void) {
    real_get_sink_input_info =
        (get_sink_input_info_fn)resolve_pulse_sym("pa_context_get_sink_input_info");
    real_get_sink_input_info_list =
        (get_sink_input_info_list_fn)resolve_pulse_sym("pa_context_get_sink_input_info_list");
}

static void sink_input_filter_cb(pa_context *c, const pa_sink_input_info *i,
                                 int eol, void *userdata) {
    struct sink_input_proxy *proxy = (struct sink_input_proxy *)userdata;

    if (eol == 0 && i != NULL) {
        if (i->corked != 0) {
            return;
        }
        proxy->cb(c, i, eol, proxy->userdata);
        return;
    }

    pa_sink_input_info_cb_t cb = proxy->cb;
    void *orig_userdata = proxy->userdata;
    free(proxy);
    cb(c, i, eol, orig_userdata);
}

pa_operation *pa_context_get_sink_input_info(
    pa_context *c, uint32_t idx, pa_sink_input_info_cb_t cb, void *userdata) {
    pthread_once(&init_once, resolve_syms);
    if (!real_get_sink_input_info) {
        return NULL;
    }
    if (!cb) {
        return real_get_sink_input_info(c, idx, cb, userdata);
    }

    struct sink_input_proxy *proxy = malloc(sizeof(*proxy));
    if (!proxy) {
        return real_get_sink_input_info(c, idx, cb, userdata);
    }
    proxy->cb = cb;
    proxy->userdata = userdata;

    pa_operation *op =
        real_get_sink_input_info(c, idx, sink_input_filter_cb, proxy);
    if (!op) {
        free(proxy);
    }
    return op;
}

pa_operation *pa_context_get_sink_input_info_list(
    pa_context *c, pa_sink_input_info_cb_t cb, void *userdata) {
    pthread_once(&init_once, resolve_syms);
    if (!real_get_sink_input_info_list) {
        return NULL;
    }
    if (!cb) {
        return real_get_sink_input_info_list(c, cb, userdata);
    }

    struct sink_input_proxy *proxy = malloc(sizeof(*proxy));
    if (!proxy) {
        return real_get_sink_input_info_list(c, cb, userdata);
    }
    proxy->cb = cb;
    proxy->userdata = userdata;

    pa_operation *op =
        real_get_sink_input_info_list(c, sink_input_filter_cb, proxy);
    if (!op) {
        free(proxy);
    }
    return op;
}
