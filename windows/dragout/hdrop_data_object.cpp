#include "hdrop_data_object.h"

#include <shlobj.h>

#include <cwchar>

namespace xue_hua_navite_drag_drop {

HGLOBAL CreateHDropGlobal(const std::vector<std::wstring>& file_paths) {
  size_t bytes = sizeof(DROPFILES);
  for (const auto& path : file_paths) {
    bytes += (path.size() + 1) * sizeof(wchar_t);
  }
  bytes += sizeof(wchar_t);  // final double-null terminator

  HGLOBAL hg = GlobalAlloc(GHND, bytes);
  if (!hg) {
    return nullptr;
  }
  auto* drop_files = static_cast<DROPFILES*>(GlobalLock(hg));
  if (!drop_files) {
    GlobalFree(hg);
    return nullptr;
  }
  drop_files->pFiles = sizeof(DROPFILES);
  drop_files->pt = {0, 0};
  drop_files->fNC = FALSE;
  drop_files->fWide = TRUE;

  wchar_t* dest = reinterpret_cast<wchar_t*>(
      reinterpret_cast<BYTE*>(drop_files) + sizeof(DROPFILES));
  for (const auto& path : file_paths) {
    const size_t len = path.size() + 1;
    wmemcpy(dest, path.c_str(), len);
    dest += len;
  }
  *dest = L'\0';
  GlobalUnlock(hg);
  return hg;
}

HDropDataObject::HDropDataObject(HGLOBAL hdrop)
    : ref_count_(1), hdrop_(hdrop) {}

HDropDataObject::~HDropDataObject() {
  if (hdrop_) {
    GlobalFree(hdrop_);
    hdrop_ = nullptr;
  }
}

STDMETHODIMP HDropDataObject::QueryInterface(REFIID riid, void** ppv) {
  if (!ppv) {
    return E_POINTER;
  }
  if (riid == IID_IUnknown || riid == IID_IDataObject) {
    *ppv = static_cast<IDataObject*>(this);
    AddRef();
    return S_OK;
  }
  *ppv = nullptr;
  return E_NOINTERFACE;
}

STDMETHODIMP_(ULONG) HDropDataObject::AddRef() {
  return InterlockedIncrement(&ref_count_);
}

STDMETHODIMP_(ULONG) HDropDataObject::Release() {
  ULONG count = InterlockedDecrement(&ref_count_);
  if (count == 0) {
    delete this;
  }
  return count;
}

STDMETHODIMP HDropDataObject::GetData(FORMATETC* pformatetc,
                                      STGMEDIUM* pmedium) {
  if (!pformatetc || !pmedium || !hdrop_) {
    return E_INVALIDARG;
  }
  if (pformatetc->cfFormat != CF_HDROP ||
      !(pformatetc->tymed & TYMED_HGLOBAL) ||
      pformatetc->dwAspect != DVASPECT_CONTENT) {
    return DV_E_FORMATETC;
  }
  HGLOBAL copy = OleDuplicateData(hdrop_, CF_HDROP, GMEM_MOVEABLE);
  if (!copy) {
    return E_OUTOFMEMORY;
  }
  pmedium->tymed = TYMED_HGLOBAL;
  pmedium->hGlobal = copy;
  pmedium->pUnkForRelease = nullptr;
  return S_OK;
}

STDMETHODIMP HDropDataObject::GetDataHere(FORMATETC*, STGMEDIUM*) {
  return E_NOTIMPL;
}

STDMETHODIMP HDropDataObject::QueryGetData(FORMATETC* pformatetc) {
  if (!pformatetc) {
    return E_INVALIDARG;
  }
  if (pformatetc->cfFormat == CF_HDROP &&
      (pformatetc->tymed & TYMED_HGLOBAL) &&
      pformatetc->dwAspect == DVASPECT_CONTENT) {
    return S_OK;
  }
  return DV_E_FORMATETC;
}

STDMETHODIMP HDropDataObject::GetCanonicalFormatEtc(
    FORMATETC*,
    FORMATETC* pformatetcOut) {
  if (!pformatetcOut) {
    return E_INVALIDARG;
  }
  pformatetcOut->ptd = nullptr;
  return DATA_S_SAMEFORMATETC;
}

STDMETHODIMP HDropDataObject::SetData(FORMATETC*, STGMEDIUM*, BOOL) {
  return E_NOTIMPL;
}

STDMETHODIMP HDropDataObject::EnumFormatEtc(DWORD dwDirection,
                                            IEnumFORMATETC** ppenumFormatEtc) {
  if (!ppenumFormatEtc) {
    return E_INVALIDARG;
  }
  if (dwDirection != DATADIR_GET) {
    return E_NOTIMPL;
  }
  FORMATETC fmt = {CF_HDROP, nullptr, DVASPECT_CONTENT, -1, TYMED_HGLOBAL};
  return SHCreateStdEnumFmtEtc(1, &fmt, ppenumFormatEtc);
}

STDMETHODIMP HDropDataObject::DAdvise(FORMATETC*, DWORD, IAdviseSink*,
                                      DWORD*) {
  return OLE_E_ADVISENOTSUPPORTED;
}

STDMETHODIMP HDropDataObject::DUnadvise(DWORD) {
  return OLE_E_ADVISENOTSUPPORTED;
}

STDMETHODIMP HDropDataObject::EnumDAdvise(IEnumSTATDATA**) {
  return OLE_E_ADVISENOTSUPPORTED;
}

}  // namespace xue_hua_navite_drag_drop
