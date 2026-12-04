#ifndef RUNNER_TRACE_H_
#define RUNNER_TRACE_H_

#include <windows.h>

#include <string>

bool TraceOn();
void Trace(const std::string& line);
void TraceStack();
void TraceMessage(HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam);

#endif
