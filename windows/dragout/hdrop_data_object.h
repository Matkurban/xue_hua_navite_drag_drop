#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_HDROP_DATA_OBJECT_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_HDROP_DATA_OBJECT_H_

#include <windows.h>
#include <ole2.h>

#include <string>
#include <vector>

namespace xue_hua_navite_drag_drop {

HGLOBAL CreateHDropGlobal(const std::vector<std::wstring>& file_paths);

class HDropDataObject : public IDataObject {
 public:
  explicit HDropDataObject(HGLOBAL hdrop);
  virtual ~HDropDataObject();

  STDMETHODIMP QueryInterface(REFIID riid, void** ppv) override;
  STDMETHODIMP_(ULONG) AddRef() override;
  STDMETHODIMP_(ULONG) Release() override;

  STDMETHODIMP GetData(FORMATETC* pformatetc, STGMEDIUM* pmedium) override;
  STDMETHODIMP GetDataHere(FORMATETC*, STGMEDIUM*) override;
  STDMETHODIMP QueryGetData(FORMATETC* pformatetc) override;
  STDMETHODIMP GetCanonicalFormatEtc(FORMATETC*,
                                     FORMATETC* pformatetcOut) override;
  STDMETHODIMP SetData(FORMATETC*, STGMEDIUM*, BOOL) override;
  STDMETHODIMP EnumFormatEtc(DWORD dwDirection,
                             IEnumFORMATETC** ppenumFormatEtc) override;
  STDMETHODIMP DAdvise(FORMATETC*, DWORD, IAdviseSink*, DWORD*) override;
  STDMETHODIMP DUnadvise(DWORD) override;
  STDMETHODIMP EnumDAdvise(IEnumSTATDATA**) override;

 private:
  LONG ref_count_;
  HGLOBAL hdrop_;
};

}  // namespace xue_hua_navite_drag_drop

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_HDROP_DATA_OBJECT_H_
