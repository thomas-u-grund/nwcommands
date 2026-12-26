/*
	nwthread.h -- the two thread calls the kernels use (pthread_create, pthread_join).  POSIX: <pthread.h>.
	Windows: the same two names on top of _beginthreadex.  <windows.h> is not included (its macros, such as
	far and near, clash with names in the kernels); the two Win32 functions needed are declared here.
*/
#ifndef NWTHREAD_H
#define NWTHREAD_H
#ifndef NW_NO_THREADS

static int nw_threads_started = 0;   /* for the test harness: threads started by this plugin so far */

#ifndef _WIN32

#include <pthread.h>
static int nw_thread_create(pthread_t *th, void *(*fn)(void *), void *arg) {
	int rc = pthread_create(th, NULL, fn, arg);
	if (rc == 0) nw_threads_started++;
	return rc;
}

#else

#include <stdlib.h>
#include <process.h>
#include <stdint.h>
__declspec(dllimport) unsigned long __stdcall WaitForSingleObject(void *handle, unsigned long milliseconds);
__declspec(dllimport) int __stdcall CloseHandle(void *handle);

typedef void *pthread_t;
typedef struct { void *(*fn)(void *); void *arg; } nw_thread_start;

static unsigned __stdcall nw_thread_entry(void *p) {
	nw_thread_start s = *(nw_thread_start *)p;
	free(p);
	s.fn(s.arg);
	return 0;
}

/* 0 = started; anything else: the caller does that share of the work itself */
static int nw_thread_create(pthread_t *th, void *(*fn)(void *), void *arg) {
	uintptr_t h;
	nw_thread_start *s = (nw_thread_start *)malloc(sizeof *s);
	if (!s) return 1;
	s->fn = fn;
	s->arg = arg;
	h = _beginthreadex(NULL, 0, nw_thread_entry, s, 0, NULL);
	if (!h) { free(s); return 1; }
	*th = (void *)h;
	nw_threads_started++;
	return 0;
}

static int pthread_join(pthread_t th, void **ret) {
	(void)ret;
	WaitForSingleObject(th, 0xFFFFFFFFul);
	CloseHandle(th);
	return 0;
}

#endif
#endif
#endif
