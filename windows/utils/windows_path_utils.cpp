#include "utils/windows_path_utils.h"

#include <windows.h>

#include <algorithm>
#include <atomic>
#include <chrono>

namespace xue_hua_navite_drag_drop {

namespace {

std::atomic<uint64_t> g_export_session_seq{0};

}  // namespace

std::string WideToUtf8(const std::wstring& wstr) {
  if (wstr.empty()) return std::string();
  int size_needed = WideCharToMultiByte(
      CP_UTF8, 0, wstr.data(), static_cast<int>(wstr.size()),
      nullptr, 0, nullptr, nullptr);
  std::string result(size_needed, 0);
  WideCharToMultiByte(
      CP_UTF8, 0, wstr.data(), static_cast<int>(wstr.size()),
      result.data(), size_needed, nullptr, nullptr);
  return result;
}

std::wstring Utf8ToWide(const std::string& str) {
  if (str.empty()) return std::wstring();
  int size_needed = MultiByteToWideChar(
      CP_UTF8, 0, str.data(), static_cast<int>(str.size()), nullptr, 0);
  std::wstring result(size_needed, 0);
  MultiByteToWideChar(
      CP_UTF8, 0, str.data(), static_cast<int>(str.size()),
      result.data(), size_needed);
  return result;
}

std::string BuildFileUri(const std::string& utf8_path) {
  std::string normalized = utf8_path;
  std::replace(normalized.begin(), normalized.end(), '\\', '/');
  if (!normalized.empty() && normalized.front() == '/') {
    return "file://" + normalized;
  }
  return "file:///" + normalized;
}

std::string SanitizeFileName(const std::string& raw_name,
                             const std::string& fallback) {
  std::string normalized = raw_name;
  std::replace(normalized.begin(), normalized.end(), '\\', '/');
  auto slash_pos = normalized.find_last_of('/');
  std::string base = (slash_pos == std::string::npos)
                         ? normalized
                         : normalized.substr(slash_pos + 1);

  std::string cleaned;
  cleaned.reserve(base.size());
  for (unsigned char ch : base) {
    if (ch < 0x20 || ch == '<' || ch == '>' || ch == ':' || ch == '"' ||
        ch == '/' || ch == '\\' || ch == '|' || ch == '?' || ch == '*') {
      cleaned.push_back('_');
    } else {
      cleaned.push_back(static_cast<char>(ch));
    }
  }

  while (!cleaned.empty() && (cleaned.back() == ' ' || cleaned.back() == '.')) {
    cleaned.pop_back();
  }
  while (!cleaned.empty() && cleaned.front() == ' ') {
    cleaned.erase(cleaned.begin());
  }

  if (cleaned.empty() || cleaned == "." || cleaned == "..") {
    return fallback;
  }
  return cleaned;
}

std::filesystem::path CreateUniqueExportSessionDir() {
  const auto now_ticks =
      std::chrono::steady_clock::now().time_since_epoch().count();
  const uint64_t seq = ++g_export_session_seq;
  std::wstring dir_name =
      L"session_" + std::to_wstring(now_ticks) + L"_" + std::to_wstring(seq);
  std::filesystem::path session_dir =
      std::filesystem::temp_directory_path() / L"xue_hua_drag_drop" / dir_name;
  std::error_code ec;
  std::filesystem::create_directories(session_dir, ec);
  return session_dir;
}

flutter::EncodableMap SerializeFileOrFolder(const std::filesystem::path& p,
                                            int depth) {
  std::error_code ec;
  bool is_dir = std::filesystem::is_directory(p, ec);
  int64_t size = 0;
  flutter::EncodableList children;

  if (is_dir && depth < 3) {
    for (const auto& entry : std::filesystem::directory_iterator(p, ec)) {
      auto child_map = SerializeFileOrFolder(entry.path(), depth + 1);
      auto it = child_map.find(flutter::EncodableValue("size"));
      if (it != child_map.end()) {
        if (auto* val = std::get_if<int64_t>(&it->second)) {
          size += *val;
        }
      }
      children.push_back(flutter::EncodableValue(child_map));
    }
  } else if (!is_dir) {
    auto fsize = std::filesystem::file_size(p, ec);
    if (!ec) {
      size = static_cast<int64_t>(fsize);
    }
  }

  std::string utf8_path = WideToUtf8(p.wstring());
  std::string utf8_name = WideToUtf8(p.filename().wstring());
  if (utf8_name.empty()) {
    utf8_name = utf8_path;
  }

  return flutter::EncodableMap{
      {flutter::EncodableValue("name"), flutter::EncodableValue(utf8_name)},
      {flutter::EncodableValue("path"), flutter::EncodableValue(utf8_path)},
      {flutter::EncodableValue("uri"),
       flutter::EncodableValue(BuildFileUri(utf8_path))},
      {flutter::EncodableValue("isDirectory"), flutter::EncodableValue(is_dir)},
      {flutter::EncodableValue("size"), flutter::EncodableValue(size)},
      {flutter::EncodableValue("children"), flutter::EncodableValue(children)},
  };
}

}  // namespace xue_hua_navite_drag_drop
