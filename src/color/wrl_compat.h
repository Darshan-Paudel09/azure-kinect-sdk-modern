// Copyright (c) Microsoft Corporation. All rights reserved.
// Licensed under the MIT License.
//
// Compatibility shim for building the Windows color-camera reader with Clang/GCC and the
// mingw-w64 headers, which ship <wrl/client.h> (ComPtr) but not <wrl/implements.h>
// (RuntimeClass, MakeAndInitialize), the WRL lock wrappers, or the camera capture-metadata
// definitions from the Windows SDK. With the Microsoft compiler this file is not used.

#ifndef K4A_WRL_COMPAT_H
#define K4A_WRL_COMPAT_H

#include <windows.h>
#include <unknwn.h>
#include <wrl/client.h>
#include <new>
#include <utility>

namespace Microsoft
{
namespace WRL
{
enum RuntimeClassType
{
    WinRt = 0x0001,
    ClassicCom = 0x0002,
};

template<unsigned int flags> struct RuntimeClassFlags
{
};

// Minimal single-interface COM object base: reference counting plus QueryInterface for
// IUnknown and the one implemented interface. This is all CMFCameraReader needs.
template<typename Flags, typename I> class RuntimeClass : public I
{
public:
    RuntimeClass() : m_refCount(1) {}
    virtual ~RuntimeClass() {}

    STDMETHODIMP QueryInterface(REFIID riid, void **ppvObject) override
    {
        if (ppvObject == nullptr)
        {
            return E_POINTER;
        }
        if (IsEqualIID(riid, __uuidof(IUnknown)) || IsEqualIID(riid, __uuidof(I)))
        {
            *ppvObject = static_cast<I *>(this);
            AddRef();
            return S_OK;
        }
        *ppvObject = nullptr;
        return E_NOINTERFACE;
    }

    STDMETHODIMP_(ULONG) AddRef() override
    {
        return (ULONG)InterlockedIncrement(&m_refCount);
    }

    STDMETHODIMP_(ULONG) Release() override
    {
        ULONG count = (ULONG)InterlockedDecrement(&m_refCount);
        if (count == 0)
        {
            delete this;
        }
        return count;
    }

private:
    volatile LONG m_refCount;
};

// Creates a T, calls T::RuntimeClassInitialize(args...), and hands back one reference.
template<typename T, typename... Args> HRESULT MakeAndInitialize(ComPtr<T> *result, Args &&... args)
{
    if (result == nullptr)
    {
        return E_POINTER;
    }
    T *object = new (std::nothrow) T();
    if (object == nullptr)
    {
        return E_OUTOFMEMORY;
    }
    HRESULT hr = object->RuntimeClassInitialize(std::forward<Args>(args)...);
    if (FAILED(hr))
    {
        object->Release();
        return hr;
    }
    result->Attach(object); // takes over the initial reference
    return S_OK;
}

namespace Wrappers
{
// Slim reader/writer lock with scope-bound lock objects, like WRL's SRWLock.
class SRWLock
{
public:
    class SyncLockExclusive
    {
    public:
        explicit SyncLockExclusive(SRWLOCK *lock) : m_lock(lock) {}
        SyncLockExclusive(SyncLockExclusive &&other) : m_lock(other.m_lock)
        {
            other.m_lock = nullptr;
        }
        ~SyncLockExclusive()
        {
            if (m_lock)
            {
                ReleaseSRWLockExclusive(m_lock);
            }
        }
        void Unlock()
        {
            if (m_lock)
            {
                ReleaseSRWLockExclusive(m_lock);
                m_lock = nullptr;
            }
        }
        SyncLockExclusive(const SyncLockExclusive &) = delete;
        SyncLockExclusive &operator=(const SyncLockExclusive &) = delete;

    private:
        SRWLOCK *m_lock;
    };

    class SyncLockShared
    {
    public:
        explicit SyncLockShared(SRWLOCK *lock) : m_lock(lock) {}
        SyncLockShared(SyncLockShared &&other) : m_lock(other.m_lock)
        {
            other.m_lock = nullptr;
        }
        ~SyncLockShared()
        {
            if (m_lock)
            {
                ReleaseSRWLockShared(m_lock);
            }
        }
        void Unlock()
        {
            if (m_lock)
            {
                ReleaseSRWLockShared(m_lock);
                m_lock = nullptr;
            }
        }
        SyncLockShared(const SyncLockShared &) = delete;
        SyncLockShared &operator=(const SyncLockShared &) = delete;

    private:
        SRWLOCK *m_lock;
    };

    SRWLock()
    {
        InitializeSRWLock(&m_srwlock);
    }

    SyncLockExclusive LockExclusive()
    {
        AcquireSRWLockExclusive(&m_srwlock);
        return SyncLockExclusive(&m_srwlock);
    }

    SyncLockShared LockShared()
    {
        AcquireSRWLockShared(&m_srwlock);
        return SyncLockShared(&m_srwlock);
    }

private:
    SRWLOCK m_srwlock;
};
} // namespace Wrappers
} // namespace WRL
} // namespace Microsoft

/// mingw-w64 declares IKsControl (ksproxy.h) without attaching its interface ID, so
// __uuidof(IKsControl) / ComPtr::As() would not link. IID_IKsControl, checked against the
// official k4a.dll: {28F54685-06FD-11D2-B27A-00A0C9223196}
#if defined(__CRT_UUID_DECL) && !defined(K4A_IKSCONTROL_UUID_DECLARED)
#define K4A_IKSCONTROL_UUID_DECLARED
struct IKsControl;
__CRT_UUID_DECL(IKsControl, 0x28F54685, 0x06FD, 0x11D2, 0xB2, 0x7A, 0x00, 0xA0, 0xC9, 0x22, 0x31, 0x96)
#endif

// ---- Camera capture metadata (Windows SDK: ksmedia.h and mfapi.h) ----

#ifndef K4A_KSCAMERA_METADATA_ITEMHEADER_DEFINED
#define K4A_KSCAMERA_METADATA_ITEMHEADER_DEFINED
typedef struct tagKSCAMERA_METADATA_ITEMHEADER
{
    ULONG MetadataId;
    ULONG Size; // Size of this header + metadata payload following
} KSCAMERA_METADATA_ITEMHEADER, *PKSCAMERA_METADATA_ITEMHEADER;
#endif

// GUID values as declared in the Windows SDK (mfapi.h, mfidl.h). Each one was checked/n// byte-for-byte against the constants embedded in the official k4a.dll 1.4.2.
static const GUID MFSampleExtension_CaptureMetadata = { 0x2EBE23A8,
                                                        0xFAF5,
                                                        0x444A,
                                                        { 0xA6, 0xA2, 0xEB, 0x81, 0x08, 0x80, 0xAB, 0x5D } };
static const GUID MF_CAPTURE_METADATA_FRAME_RAWSTREAM = { 0x9252077B,
                                                          0x2680,
                                                          0x49B9,
                                                          { 0xAE, 0x02, 0xB1, 0x90, 0x75, 0x97, 0x3B, 0x70 } };
static const GUID MF_CAPTURE_METADATA_EXPOSURE_TIME = { 0x16B9AE99,
                                                        0xCD84,
                                                        0x4063,
                                                        { 0x87, 0x9D, 0xA2, 0x8C, 0x76, 0x33, 0x72, 0x9E } };
static const GUID MF_CAPTURE_METADATA_ISO_SPEED = { 0xE528A68F,
                                                    0xB2E3,
                                                    0x44FE,
                                                    { 0x8B, 0x65, 0x07, 0xBF, 0x4B, 0x5A, 0x13, 0xFF } };
static const GUID MF_CAPTURE_METADATA_WHITEBALANCE = { 0xC736FD77,
                                                       0x0FB9,
                                                       0x4E2E,
                                                       { 0x97, 0xA2, 0xFC, 0xD4, 0x90, 0x73, 0x9E, 0xE9 } };
static const GUID MF_XVP_DISABLE_FRC = { 0x2C0AFA19, 0x7A97, 0x4D5A, { 0x9E, 0xE8, 0x16, 0xD4, 0xFC, 0x51, 0x8D, 0x8C } };
static const GUID MFSampleExtension_DeviceTimestamp = { 0x8F3E35E7,
                                                        0x2DCD,
                                                        0x4887,
                                                        { 0x86, 0x22, 0x2A, 0x58, 0xBA, 0xA6, 0x52, 0xB0 } };

#endif // K4A_WRL_COMPAT_H
