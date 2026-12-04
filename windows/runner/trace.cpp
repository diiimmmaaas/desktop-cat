#include "trace.h"

#include <cstdio>

bool TraceOn() {
  static const bool on = GetEnvironmentVariableW(L"DESKTOP_CAT_TRACE", nullptr, 0) > 0;
  return on;
}

void Trace(const std::string& line) {
  if (!TraceOn()) return;
  wchar_t dir[MAX_PATH];
  if (!GetTempPathW(MAX_PATH, dir)) return;
  std::wstring path = std::wstring(dir) + L"desktop_cat_trace.txt";
  FILE* file = nullptr;
  if (_wfopen_s(&file, path.c_str(), L"a") != 0 || !file) return;
  HWND foreground = GetForegroundWindow();
  DWORD pid = 0;
  if (foreground) GetWindowThreadProcessId(foreground, &pid);
  fprintf(file, "%llu fg=%p%s %s\n", GetTickCount64(), foreground,
          pid == GetCurrentProcessId() ? "(ours)" : "", line.c_str());
  fclose(file);
}

void TraceStack() {
  if (!TraceOn()) return;
  void* frames[32];
  const USHORT count = CaptureStackBackTrace(1, 32, frames, nullptr);
  std::string text = "  stack:";
  for (USHORT i = 0; i < count; i++) {
    HMODULE module = nullptr;
    char name[MAX_PATH] = "?";
    if (GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS |
                               GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                           static_cast<LPCSTR>(frames[i]), &module) &&
        module) {
      GetModuleFileNameA(module, name, MAX_PATH);
    }
    const char* base = strrchr(name, '\\');
    char entry[MAX_PATH + 32];
    snprintf(entry, sizeof(entry), " %s+0x%llx", base ? base + 1 : name,
             static_cast<unsigned long long>(reinterpret_cast<char*>(frames[i]) -
                                             reinterpret_cast<char*>(module)));
    text += entry;
  }
  Trace(text);
}

void TraceMessage(HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam) {
  if (!TraceOn()) return;
  char line[160];
  switch (message) {
    case WM_ACTIVATE:
      snprintf(line, sizeof(line), "WM_ACTIVATE %llu other=%p", static_cast<unsigned long long>(LOWORD(wparam)),
               reinterpret_cast<HWND>(lparam));
      Trace(line);
      if (LOWORD(wparam) != WA_INACTIVE) TraceStack();
      break;
    case WM_ACTIVATEAPP:
      snprintf(line, sizeof(line), "WM_ACTIVATEAPP %llu", static_cast<unsigned long long>(wparam));
      Trace(line);
      break;
    case WM_NCACTIVATE:
      snprintf(line, sizeof(line), "WM_NCACTIVATE %llu", static_cast<unsigned long long>(wparam));
      Trace(line);
      break;
    case WM_SETFOCUS:
      Trace("WM_SETFOCUS");
      break;
    case WM_SHOWWINDOW:
      snprintf(line, sizeof(line), "WM_SHOWWINDOW %llu", static_cast<unsigned long long>(wparam));
      Trace(line);
      break;
    case WM_WINDOWPOSCHANGING: {
      const auto* pos = reinterpret_cast<WINDOWPOS*>(lparam);
      if (pos && !(pos->flags & SWP_NOACTIVATE)) {
        snprintf(line, sizeof(line), "WM_WINDOWPOSCHANGING without NOACTIVATE flags=0x%x", pos->flags);
        Trace(line);
        TraceStack();
      }
      break;
    }
  }
}
