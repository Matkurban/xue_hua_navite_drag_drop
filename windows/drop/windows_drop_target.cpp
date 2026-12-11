#include "drop/windows_drop_target.h"

#include <shellapi.h>

#include <filesystem>
#include <memory>
#include <string>

#include "utils/windows_path_utils.h"
#include "xue_hua_navite_drag_drop_plugin.h"

namespace xue_hua_navite_drag_drop {

WindowsDropTarget::WindowsDropTarget(XueHuaNaviteDragDropPlugin* plugin)
    : ref_count_(1), plugin_(plugin) {}

STDMETHODIMP WindowsDropTarget::QueryInterface(REFIID riid, void** ppv) {
  if (!ppv) {
    return E_POINTER;
  }
  if (riid == IID_IUnknown || riid == IID_IDropTarget) {
    *ppv = static_cast<IDropTarget*>(this);
    AddRef();
    return S_OK;
  }
  *ppv = nullptr;
  return E_NOINTERFACE;
}

STDMETHODIMP_(ULONG) WindowsDropTarget::AddRef() {
  return InterlockedIncrement(&ref_count_);
}

STDMETHODIMP_(ULONG) WindowsDropTarget::Release() {
  ULONG count = InterlockedDecrement(&ref_count_);
  if (count == 0) {
    delete this;
  }
  return count;
}

DWORD WindowsDropTarget::ResolveAllowedEffect(DWORD allowed) const {
  DWORD desired = plugin_->current_drop_effect();
  if (desired == DROPEFFECT_NONE || allowed == DROPEFFECT_NONE) {
    return DROPEFFECT_NONE;
  }
  if ((desired & allowed) != 0) {
    return desired;
  }
  if ((allowed & DROPEFFECT_COPY) != 0) {
    return DROPEFFECT_COPY;
  }
  if ((allowed & DROPEFFECT_MOVE) != 0) {
    return DROPEFFECT_MOVE;
  }
  if ((allowed & DROPEFFECT_LINK) != 0) {
    return DROPEFFECT_LINK;
  }
  return DROPEFFECT_NONE;
}

STDMETHODIMP WindowsDropTarget::DragEnter(IDataObject* /*pDataObj*/,
                                          DWORD /*grfKeyState*/,
                                          POINTL pt,
                                          DWORD* pdwEffect) {
  if (!pdwEffect) {
    return E_INVALIDARG;
  }
  const DWORD allowed = *pdwEffect;
  auto coords = ConvertPoint(pt);
  if (plugin_->channel()) {
    plugin_->channel()->InvokeMethod(
        "onDragEntered",
        std::make_unique<flutter::EncodableValue>(coords));
  }
  *pdwEffect = ResolveAllowedEffect(allowed);
  return S_OK;
}

STDMETHODIMP WindowsDropTarget::DragOver(DWORD /*grfKeyState*/,
                                         POINTL pt,
                                         DWORD* pdwEffect) {
  if (!pdwEffect) {
    return E_INVALIDARG;
  }
  const DWORD allowed = *pdwEffect;
  auto coords = ConvertPoint(pt);
  if (plugin_->channel()) {
    plugin_->channel()->InvokeMethod(
        "onDragUpdated",
        std::make_unique<flutter::EncodableValue>(coords));
  }
  *pdwEffect = ResolveAllowedEffect(allowed);
  return S_OK;
}

STDMETHODIMP WindowsDropTarget::DragLeave() {
  if (plugin_->channel()) {
    plugin_->channel()->InvokeMethod(
        "onDragExited",
        std::make_unique<flutter::EncodableValue>());
  }
  return S_OK;
}

STDMETHODIMP WindowsDropTarget::Drop(IDataObject* pDataObj,
                                     DWORD /*grfKeyState*/,
                                     POINTL pt,
                                     DWORD* pdwEffect) {
  if (!pdwEffect) {
    return E_INVALIDARG;
  }
  const DWORD allowed = *pdwEffect;
  const DWORD resolved_effect = ResolveAllowedEffect(allowed);
  if (resolved_effect == DROPEFFECT_NONE || !pDataObj) {
    *pdwEffect = DROPEFFECT_NONE;
    return S_OK;
  }

  FORMATETC fmt = {CF_HDROP, nullptr, DVASPECT_CONTENT, -1, TYMED_HGLOBAL};
  STGMEDIUM stg = {};
  flutter::EncodableList dropped_items;

  if (SUCCEEDED(pDataObj->GetData(&fmt, &stg))) {
    HDROP hdrop = static_cast<HDROP>(GlobalLock(stg.hGlobal));
    if (hdrop) {
      UINT file_count = DragQueryFileW(hdrop, 0xFFFFFFFF, nullptr, 0);
      for (UINT i = 0; i < file_count; ++i) {
        UINT len = DragQueryFileW(hdrop, i, nullptr, 0);
        if (len > 0) {
          std::wstring path_buf(len + 1, L'\0');
          DragQueryFileW(hdrop, i, path_buf.data(), len + 1);
          path_buf.resize(len);
          dropped_items.push_back(flutter::EncodableValue(
              SerializeFileOrFolder(std::filesystem::path(path_buf), 0)));
        }
      }
      GlobalUnlock(stg.hGlobal);
    }
    ReleaseStgMedium(&stg);
  }

  auto payload = ConvertPoint(pt);
  payload[flutter::EncodableValue("items")] =
      flutter::EncodableValue(dropped_items);
  if (plugin_->channel()) {
    plugin_->channel()->InvokeMethod(
        "onPerformDrop",
        std::make_unique<flutter::EncodableValue>(payload));
  }

  *pdwEffect = resolved_effect;
  return S_OK;
}

flutter::EncodableMap WindowsDropTarget::ConvertPoint(POINTL pt) const {
  POINT client_pt = {pt.x, pt.y};
  HWND hwnd = plugin_->GetHwnd();
  double scale = 1.0;
  if (hwnd) {
    ScreenToClient(hwnd, &client_pt);
    UINT dpi = GetDpiForWindow(hwnd);
    if (dpi > 0) {
      scale = static_cast<double>(dpi) / 96.0;
    }
  }
  return flutter::EncodableMap{
      {flutter::EncodableValue("x"),
       flutter::EncodableValue(static_cast<double>(client_pt.x) / scale)},
      {flutter::EncodableValue("y"),
       flutter::EncodableValue(static_cast<double>(client_pt.y) / scale)},
  };
}

}  // namespace xue_hua_navite_drag_drop
