#ifndef RUNNER_WINDOW_LIST_H_
#define RUNNER_WINDOW_LIST_H_

#include <flutter/encodable_value.h>
#include <windows.h>

flutter::EncodableList ListDesktopWindows(HWND flutter_window);

#endif  // RUNNER_WINDOW_LIST_H_
