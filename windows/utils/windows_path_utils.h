#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_WINDOWS_PATH_UTILS_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_WINDOWS_PATH_UTILS_H_

#include <flutter/encodable_value.h>

#include <filesystem>
#include <string>

namespace xue_hua_navite_drag_drop {

std::string WideToUtf8(const std::wstring& wstr);
std::wstring Utf8ToWide(const std::string& str);
std::string BuildFileUri(const std::string& utf8_path);
std::string SanitizeFileName(const std::string& raw_name,
                             const std::string& fallback = "exported_file");
std::filesystem::path CreateUniqueExportSessionDir();
flutter::EncodableMap SerializeFileOrFolder(const std::filesystem::path& p,
                                            int depth);

}  // namespace xue_hua_navite_drag_drop

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_WINDOWS_PATH_UTILS_H_
