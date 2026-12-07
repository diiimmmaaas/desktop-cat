#include "window_list.h"

#include <dwmapi.h>

#include <cstdint>
#include <string>

namespace {

struct EnumState {
  double scale;
  RECT origin;
  DWORD own_pid;
  flutter::EncodableList* out;
};

bool IsShellClass(HWND hwnd) {
  wchar_t name[64] = {};
  if (GetClassNameW(hwnd, name, 64) == 0) {
    return false;
  }
  std::wstring cls(name);
  return cls == L"Progman" || cls == L"WorkerW" || cls == L"Shell_TrayWnd";
}

BOOL CALLBACK Collect(HWND hwnd, LPARAM param) {
  auto* state = reinterpret_cast<EnumState*>(param);
  if (!IsWindowVisible(hwnd) || IsIconic(hwnd)) {
    return TRUE;
  }
  LONG_PTR ex = GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
  if (ex & WS_EX_TOOLWINDOW) {
    return TRUE;
  }
  if ((ex & WS_EX_LAYERED) && (ex & WS_EX_TRANSPARENT)) {
    return TRUE;
  }
  if (ex & WS_EX_LAYERED) {
    BYTE alpha = 255;
    DWORD flags = 0;
    if (GetLayeredWindowAttributes(hwnd, nullptr, &alpha, &flags) &&
        (flags & LWA_ALPHA) && alpha == 0) {
      return TRUE;
    }
  }
  DWORD cloaked = 0;
  if (FAILED(DwmGetWindowAttribute(hwnd, DWMWA_CLOAKED, &cloaked,
                                   sizeof(cloaked))) ||
      cloaked != 0) {
    return TRUE;
  }
  DWORD pid = 0;
  GetWindowThreadProcessId(hwnd, &pid);
  if (pid == state->own_pid || IsShellClass(hwnd)) {
    return TRUE;
  }
  RECT rect;
  if (FAILED(DwmGetWindowAttribute(hwnd, DWMWA_EXTENDED_FRAME_BOUNDS, &rect,
                                   sizeof(rect)))) {
    return TRUE;
  }
  double left = (rect.left - state->origin.left) / state->scale;
  double top = (rect.top - state->origin.top) / state->scale;
  double width = (rect.right - rect.left) / state->scale;
  double height = (rect.bottom - rect.top) / state->scale;
  if (width < 100 || height < 50) {
    return TRUE;
  }
  state->out->push_back(flutter::EncodableValue(flutter::EncodableMap{
      {flutter::EncodableValue("id"),
       flutter::EncodableValue(static_cast<int64_t>(
           reinterpret_cast<intptr_t>(hwnd)))},
      {flutter::EncodableValue("left"), flutter::EncodableValue(left)},
      {flutter::EncodableValue("top"), flutter::EncodableValue(top)},
      {flutter::EncodableValue("width"), flutter::EncodableValue(width)},
      {flutter::EncodableValue("height"), flutter::EncodableValue(height)},
  }));
  return TRUE;
}

}  // namespace

flutter::EncodableList ListDesktopWindows(HWND flutter_window) {
  UINT dpi = GetDpiForWindow(flutter_window);
  if (dpi == 0) {
    dpi = 96;
  }
  RECT origin = {};
  GetWindowRect(flutter_window, &origin);
  flutter::EncodableList list;
  EnumState state{dpi / 96.0, origin, GetCurrentProcessId(), &list};
  EnumWindows(Collect, reinterpret_cast<LPARAM>(&state));
  return list;
}
