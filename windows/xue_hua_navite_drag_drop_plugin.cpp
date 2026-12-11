#include "xue_hua_navite_drag_drop_plugin.h"

#include <flutter/encodable_value.h>
#include <flutter/method_result_functions.h>

#include <filesystem>

#include "dragout/hdrop_data_object.h"
#include "dragout/simple_drop_source.h"
#include "drop/windows_drop_target.h"
#include "utils/windows_path_utils.h"

namespace xue_hua_navite_drag_drop {

// static
void XueHuaNaviteDragDropPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows *registrar) {
  auto channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          registrar->messenger(), "xue_hua_navite_drag_drop",
          &flutter::StandardMethodCodec::GetInstance());

  auto plugin = std::make_unique<XueHuaNaviteDragDropPlugin>(
      registrar, std::move(channel));

  plugin->channel()->SetMethodCallHandler(
      [plugin_pointer = plugin.get()](const auto &call, auto result) {
        plugin_pointer->HandleMethodCall(call, std::move(result));
      });

  registrar->AddPlugin(std::move(plugin));
}

XueHuaNaviteDragDropPlugin::XueHuaNaviteDragDropPlugin() {
  ole_initialized_ = SUCCEEDED(OleInitialize(nullptr));
}

XueHuaNaviteDragDropPlugin::XueHuaNaviteDragDropPlugin(
    flutter::PluginRegistrarWindows *registrar,
    std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel)
    : registrar_(registrar), channel_(std::move(channel)) {
  ole_initialized_ = SUCCEEDED(OleInitialize(nullptr));
}

XueHuaNaviteDragDropPlugin::~XueHuaNaviteDragDropPlugin() {
  *alive_ = false;
  RevokeCurrentDropTarget();
  if (ole_initialized_) {
    OleUninitialize();
    ole_initialized_ = false;
  }
}

HWND XueHuaNaviteDragDropPlugin::GetHwnd() const {
  if (registrar_ && registrar_->GetView()) {
    return registrar_->GetView()->GetNativeWindow();
  }
  return nullptr;
}

void XueHuaNaviteDragDropPlugin::RevokeCurrentDropTarget() {
  if (registered_hwnd_ && drop_target_) {
    RevokeDragDrop(registered_hwnd_);
    drop_target_->Release();
    drop_target_ = nullptr;
    registered_hwnd_ = nullptr;
  }
}

void XueHuaNaviteDragDropPlugin::EnsureDropTargetRegistered() {
  HWND hwnd = GetHwnd();
  if (!hwnd || registered_hwnd_ == hwnd) {
    return;
  }
  RevokeCurrentDropTarget();
  auto* target = new WindowsDropTarget(this);
  if (SUCCEEDED(RegisterDragDrop(hwnd, target))) {
    drop_target_ = target;
    registered_hwnd_ = hwnd;
  } else {
    target->Release();
  }
}

void XueHuaNaviteDragDropPlugin::NotifyDragOutEnded(bool success) {
  if (!channel_) {
    return;
  }
  channel_->InvokeMethod(
      "onDragOutEnded",
      std::make_unique<flutter::EncodableValue>(flutter::EncodableMap{
          {flutter::EncodableValue("success"), flutter::EncodableValue(success)},
      }));
}

void XueHuaNaviteDragDropPlugin::StartDragOutWithPaths(
    const std::vector<std::wstring>& file_paths) {
  std::vector<std::wstring> existing_paths;
  existing_paths.reserve(file_paths.size());
  for (const auto& path : file_paths) {
    std::error_code ec;
    if (!path.empty() && std::filesystem::exists(path, ec) && !ec) {
      existing_paths.push_back(path);
    }
  }
  if (existing_paths.empty()) {
    NotifyDragOutEnded(false);
    return;
  }

  const bool button_down =
      (GetAsyncKeyState(VK_LBUTTON) & 0x8000) != 0 ||
      (GetAsyncKeyState(VK_RBUTTON) & 0x8000) != 0;
  if (!button_down) {
    NotifyDragOutEnded(false);
    return;
  }

  HGLOBAL hdrop = CreateHDropGlobal(existing_paths);
  IDataObject* data_obj = hdrop ? new HDropDataObject(hdrop) : nullptr;

  bool drag_succeeded = false;
  if (data_obj) {
    auto* drop_source = new SimpleDropSource();
    DWORD effect = DROPEFFECT_NONE;
    HRESULT drag_hr = DoDragDrop(
        data_obj, drop_source, DROPEFFECT_COPY | DROPEFFECT_MOVE, &effect);
    drag_succeeded = (drag_hr == DRAGDROP_S_DROP && effect != DROPEFFECT_NONE);
    drop_source->Release();
    data_obj->Release();
  }

  NotifyDragOutEnded(drag_succeeded);
}

void XueHuaNaviteDragDropPlugin::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue> &method_call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const auto& method = method_call.method_name();

  if (method == "initDragDrop") {
    EnsureDropTargetRegistered();
    result->Success();
    return;
  }

  if (method == "setDropEffect") {
    if (const auto* args = std::get_if<flutter::EncodableMap>(method_call.arguments())) {
      auto it = args->find(flutter::EncodableValue("operation"));
      if (it != args->end()) {
        if (const auto* op = std::get_if<std::string>(&it->second)) {
          if (*op == "none") {
            current_drop_effect_ = DROPEFFECT_NONE;
          } else if (*op == "move") {
            current_drop_effect_ = DROPEFFECT_MOVE;
          } else if (*op == "link") {
            current_drop_effect_ = DROPEFFECT_LINK;
          } else {
            current_drop_effect_ = DROPEFFECT_COPY;
          }
        }
      }
    }
    result->Success();
    return;
  }

  if (method == "startDragOut") {
    EnsureDropTargetRegistered();
    const auto* args = std::get_if<flutter::EncodableMap>(method_call.arguments());
    if (!args) {
      result->Success(flutter::EncodableValue(false));
      return;
    }
    auto items_it = args->find(flutter::EncodableValue("items"));
    if (items_it == args->end()) {
      result->Success(flutter::EncodableValue(false));
      return;
    }
    const auto* items_list = std::get_if<flutter::EncodableList>(&items_it->second);
    if (!items_list || items_list->empty()) {
      result->Success(flutter::EncodableValue(false));
      return;
    }

    auto resolved_paths = std::make_shared<std::vector<std::wstring>>();
    auto pending_async = std::make_shared<int>(0);
    std::filesystem::path session_dir;
    size_t async_index = 0;

    for (const auto& item_val : *items_list) {
      const auto* item_map = std::get_if<flutter::EncodableMap>(&item_val);
      if (!item_map) continue;

      bool is_async = false;
      auto async_it = item_map->find(flutter::EncodableValue("isAsync"));
      if (async_it != item_map->end()) {
        if (const auto* b = std::get_if<bool>(&async_it->second)) is_async = *b;
      }

      std::string file_path_str;
      auto path_it = item_map->find(flutter::EncodableValue("filePath"));
      if (path_it != item_map->end()) {
        if (const auto* s = std::get_if<std::string>(&path_it->second)) {
          file_path_str = *s;
        }
      }

      if (!is_async) {
        if (file_path_str.empty()) {
          continue;
        }
        std::wstring wide_path = Utf8ToWide(file_path_str);
        std::error_code exists_ec;
        if (std::filesystem::exists(wide_path, exists_ec) && !exists_ec) {
          resolved_paths->push_back(std::move(wide_path));
        }
        continue;
      }

      if (!channel_) {
        continue;
      }

      if (session_dir.empty()) {
        session_dir = CreateUniqueExportSessionDir();
      }

      std::string item_id;
      std::string file_name = "exported_file";
      auto id_it = item_map->find(flutter::EncodableValue("id"));
      if (id_it != item_map->end()) {
        if (const auto* s = std::get_if<std::string>(&id_it->second)) item_id = *s;
      }
      auto name_it = item_map->find(flutter::EncodableValue("fileName"));
      if (name_it != item_map->end()) {
        if (const auto* s = std::get_if<std::string>(&name_it->second)) file_name = *s;
      }

      std::filesystem::path item_dir =
          session_dir / (L"item_" + std::to_wstring(async_index++));
      std::error_code dir_ec;
      std::filesystem::create_directories(item_dir, dir_ec);
      std::string safe_name = SanitizeFileName(file_name, "exported_file");
      std::filesystem::path target_file = item_dir / Utf8ToWide(safe_name);
      std::wstring target_wide = target_file.wstring();
      std::string target_utf8 = WideToUtf8(target_wide);

      (*pending_async)++;
      auto alive = alive_;
      channel_->InvokeMethod(
          "onRequestAsyncFileWrite",
          std::make_unique<flutter::EncodableValue>(flutter::EncodableMap{
              {flutter::EncodableValue("id"), flutter::EncodableValue(item_id)},
              {flutter::EncodableValue("destinationPath"),
               flutter::EncodableValue(target_utf8)},
          }),
          std::make_unique<flutter::MethodResultFunctions<flutter::EncodableValue>>(
              [this, alive, resolved_paths, pending_async, target_wide](
                  const flutter::EncodableValue* reply) {
                if (!*alive) {
                  return;
                }
                if (reply) {
                  if (const auto* ok = std::get_if<bool>(reply); ok && *ok) {
                    resolved_paths->push_back(target_wide);
                  }
                }
                (*pending_async)--;
                if (*pending_async == 0) {
                  StartDragOutWithPaths(*resolved_paths);
                }
              },
              [this, alive, resolved_paths, pending_async](
                  const std::string&, const std::string&,
                  const flutter::EncodableValue*) {
                if (!*alive) {
                  return;
                }
                (*pending_async)--;
                if (*pending_async == 0) {
                  StartDragOutWithPaths(*resolved_paths);
                }
              },
              [this, alive, resolved_paths, pending_async]() {
                if (!*alive) {
                  return;
                }
                (*pending_async)--;
                if (*pending_async == 0) {
                  StartDragOutWithPaths(*resolved_paths);
                }
              }));
    }

    if (*pending_async == 0) {
      if (resolved_paths->empty()) {
        result->Success(flutter::EncodableValue(false));
        return;
      }
      result->Success(flutter::EncodableValue(true));
      StartDragOutWithPaths(*resolved_paths);
      return;
    }

    result->Success(flutter::EncodableValue(true));
    return;
  }

  result->NotImplemented();
}

}  // namespace xue_hua_navite_drag_drop
