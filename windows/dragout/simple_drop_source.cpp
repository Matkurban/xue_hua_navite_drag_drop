#include "dragout/simple_drop_source.h"

namespace xue_hua_navite_drag_drop {

SimpleDropSource::SimpleDropSource() : ref_count_(1) {}

STDMETHODIMP SimpleDropSource::QueryInterface(REFIID riid, void** ppv) {
  if (!ppv) {
    return E_POINTER;
  }
  if (riid == IID_IUnknown || riid == IID_IDropSource) {
    *ppv = static_cast<IDropSource*>(this);
    AddRef();
    return S_OK;
  }
  *ppv = nullptr;
  return E_NOINTERFACE;
}

STDMETHODIMP_(ULONG) SimpleDropSource::AddRef() {
  return InterlockedIncrement(&ref_count_);
}

STDMETHODIMP_(ULONG) SimpleDropSource::Release() {
  ULONG count = InterlockedDecrement(&ref_count_);
  if (count == 0) {
    delete this;
  }
  return count;
}

STDMETHODIMP SimpleDropSource::QueryContinueDrag(BOOL fEscapePressed,
                                                 DWORD grfKeyState) {
  if (fEscapePressed) {
    return DRAGDROP_S_CANCEL;
  }
  if (!(grfKeyState & MK_LBUTTON)) {
    return DRAGDROP_S_DROP;
  }
  return S_OK;
}

STDMETHODIMP SimpleDropSource::GiveFeedback(DWORD /*dwEffect*/) {
  return DRAGDROP_S_USEDEFAULTCURSORS;
}

}  // namespace xue_hua_navite_drag_drop
