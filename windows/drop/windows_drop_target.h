#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_WINDOWS_DROP_TARGET_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_WINDOWS_DROP_TARGET_H_

#include <windows.h>
#include <ole2.h>

#include <flutter/encodable_value.h>

namespace xue_hua_navite_drag_drop {

class XueHuaNaviteDragDropPlugin;

class WindowsDropTarget : public IDropTarget {
 public:
  explicit WindowsDropTarget(XueHuaNaviteDragDropPlugin* plugin);
  virtual ~WindowsDropTarget() = default;

  STDMETHODIMP QueryInterface(REFIID riid, void** ppv) override;
  STDMETHODIMP_(ULONG) AddRef() override;
  STDMETHODIMP_(ULONG) Release() override;

  STDMETHODIMP DragEnter(IDataObject* pDataObj, DWORD grfKeyState,
                         POINTL pt, DWORD* pdwEffect) override;
  STDMETHODIMP DragOver(DWORD grfKeyState, POINTL pt,
                        DWORD* pdwEffect) override;
  STDMETHODIMP DragLeave() override;
  STDMETHODIMP Drop(IDataObject* pDataObj, DWORD grfKeyState,
                    POINTL pt, DWORD* pdwEffect) override;

 private:
  DWORD ResolveAllowedEffect(DWORD allowed) const;
  flutter::EncodableMap ConvertPoint(POINTL pt) const;

  LONG ref_count_;
  XueHuaNaviteDragDropPlugin* plugin_;
};

}  // namespace xue_hua_navite_drag_drop

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_WINDOWS_DROP_TARGET_H_
