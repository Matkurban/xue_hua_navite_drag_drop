#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_SIMPLE_DROP_SOURCE_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_SIMPLE_DROP_SOURCE_H_

#include <windows.h>
#include <ole2.h>

namespace xue_hua_navite_drag_drop {

class SimpleDropSource : public IDropSource {
 public:
  SimpleDropSource();
  virtual ~SimpleDropSource() = default;

  STDMETHODIMP QueryInterface(REFIID riid, void** ppv) override;
  STDMETHODIMP_(ULONG) AddRef() override;
  STDMETHODIMP_(ULONG) Release() override;

  STDMETHODIMP QueryContinueDrag(BOOL fEscapePressed,
                                 DWORD grfKeyState) override;
  STDMETHODIMP GiveFeedback(DWORD dwEffect) override;

 private:
  LONG ref_count_;
};

}  // namespace xue_hua_navite_drag_drop

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_SIMPLE_DROP_SOURCE_H_
