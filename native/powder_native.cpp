// powder_native.cpp — Acelerador nativo C++20 + OpenMP (GDExtension Godot 4.3+)
// para "xtoxicojr powder project" (optimizado para Ryzen 9 5950X 16C/32T).
// Mantiene 100% compatibilidad de reglas y colores con GDScript/Web.

#include "gdextension_interface.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <omp.h>
#include <vector>

namespace {

// ============================================================================
// Interfaz GDExtension mínima sin dependencias externas
// ============================================================================

struct GDVariant { alignas(8) uint8_t opaque[24]; };
struct GDString { alignas(8) uint8_t opaque[8]; };
struct GDStringName { alignas(8) uint8_t opaque[8]; };
struct GDDictionary { alignas(8) uint8_t opaque[8]; };
struct GDPacked { alignas(8) uint8_t opaque[16]; };
struct GDVector3 { float x, y, z; };

struct GDApi {
    GDExtensionClassLibraryPtr library = nullptr;

    GDExtensionInterfaceClassdbConstructObject classdb_construct_object = nullptr;
    GDExtensionInterfaceClassdbRegisterExtensionClass3 classdb_register_extension_class3 = nullptr;
    GDExtensionInterfaceClassdbRegisterExtensionClassMethod classdb_register_extension_class_method = nullptr;
    GDExtensionInterfaceClassdbUnregisterExtensionClass classdb_unregister_extension_class = nullptr;
    GDExtensionInterfaceObjectSetInstance object_set_instance = nullptr;

    GDExtensionInterfaceStringNewWithUtf8Chars string_new_with_utf8_chars = nullptr;
    GDExtensionInterfaceStringNameNewWithUtf8Chars string_name_new_with_utf8_chars = nullptr;

    GDExtensionInterfaceVariantNewCopy variant_new_copy = nullptr;
    GDExtensionInterfaceVariantNewNil variant_new_nil = nullptr;
    GDExtensionInterfaceVariantDestroy variant_destroy = nullptr;
    GDExtensionInterfaceVariantGetType variant_get_type = nullptr;
    GDExtensionInterfaceVariantCall variant_call = nullptr;
    GDExtensionInterfaceGetVariantFromTypeConstructor get_variant_from_type = nullptr;
    GDExtensionInterfaceGetVariantToTypeConstructor get_variant_to_type = nullptr;
    GDExtensionInterfaceVariantGetPtrConstructor get_ptr_constructor = nullptr;
    GDExtensionInterfaceVariantGetPtrDestructor get_ptr_destructor = nullptr;

    GDExtensionInterfaceDictionaryOperatorIndex dict_op_index = nullptr;
    GDExtensionInterfaceDictionaryOperatorIndexConst dict_op_index_const = nullptr;

    GDExtensionInterfacePackedByteArrayOperatorIndex pba_index = nullptr;
    GDExtensionInterfacePackedByteArrayOperatorIndexConst pba_index_const = nullptr;
    GDExtensionInterfacePackedInt32ArrayOperatorIndex pi32_index = nullptr;
    GDExtensionInterfacePackedInt32ArrayOperatorIndexConst pi32_index_const = nullptr;
    GDExtensionInterfacePackedFloat32ArrayOperatorIndex pf32_index = nullptr;
    GDExtensionInterfacePackedFloat32ArrayOperatorIndexConst pf32_index_const = nullptr;

    // Converters cached
    GDExtensionVariantFromTypeConstructorFunc from_bool = nullptr;
    GDExtensionVariantFromTypeConstructorFunc from_int = nullptr;
    GDExtensionVariantFromTypeConstructorFunc from_float = nullptr;
    GDExtensionVariantFromTypeConstructorFunc from_string = nullptr;
    GDExtensionVariantFromTypeConstructorFunc from_vector3 = nullptr;
    GDExtensionVariantFromTypeConstructorFunc from_dict = nullptr;
    GDExtensionVariantFromTypeConstructorFunc from_pba = nullptr;
    GDExtensionVariantFromTypeConstructorFunc from_pi32 = nullptr;
    GDExtensionVariantFromTypeConstructorFunc from_pf32 = nullptr;

    GDExtensionTypeFromVariantConstructorFunc to_bool = nullptr;
    GDExtensionTypeFromVariantConstructorFunc to_int = nullptr;
    GDExtensionTypeFromVariantConstructorFunc to_float = nullptr;
    GDExtensionTypeFromVariantConstructorFunc to_dict = nullptr;
    GDExtensionTypeFromVariantConstructorFunc to_pba = nullptr;
    GDExtensionTypeFromVariantConstructorFunc to_pi32 = nullptr;
    GDExtensionTypeFromVariantConstructorFunc to_pf32 = nullptr;

    GDExtensionPtrConstructor ctor_dict = nullptr;
    GDExtensionPtrConstructor ctor_pba = nullptr;
    GDExtensionPtrConstructor ctor_pi32 = nullptr;
    GDExtensionPtrConstructor ctor_pf32 = nullptr;

    GDExtensionPtrDestructor dtor_string = nullptr;
    GDExtensionPtrDestructor dtor_string_name = nullptr;
    GDExtensionPtrDestructor dtor_dict = nullptr;
    GDExtensionPtrDestructor dtor_pba = nullptr;
    GDExtensionPtrDestructor dtor_pi32 = nullptr;
    GDExtensionPtrDestructor dtor_pf32 = nullptr;

    GDStringName sn_refcounted;
    GDStringName sn_class;
    GDStringName sn_size;
    GDStringName sn_resize;
    GDStringName sn_empty;
};

static GDApi g_api;

template <typename T>
static T load_fn(GDExtensionInterfaceGetProcAddress gpa, const char *name) {
    return reinterpret_cast<T>(reinterpret_cast<void *>(gpa(name)));
}

static GDStringName make_sn(const char *s) {
    GDStringName sn{};
    g_api.string_name_new_with_utf8_chars(&sn, s);
    return sn;
}

static void free_sn(GDStringName &sn) {
    if (g_api.dtor_string_name) g_api.dtor_string_name(&sn);
}

static GDVariant make_str_variant(const char *s) {
    GDString gs{};
    g_api.string_new_with_utf8_chars(&gs, s);
    GDVariant v{};
    g_api.from_string(&v, &gs);
    g_api.dtor_string(&gs);
    return v;
}

static GDVariant make_int_variant(int64_t val) {
    GDVariant v{};
    g_api.from_int(&v, &val);
    return v;
}

static GDVariant make_float_variant(double val) {
    GDVariant v{};
    g_api.from_float(&v, &val);
    return v;
}

static GDVariant make_bool_variant(bool val) {
    GDExtensionBool b = val ? 1 : 0;
    GDVariant v{};
    g_api.from_bool(&v, &b);
    return v;
}

static GDVariant make_vec3_variant(float x, float y, float z) {
    GDVector3 vec{x, y, z};
    GDVariant v{};
    g_api.from_vector3(&v, &vec);
    return v;
}

static void dict_set(GDDictionary &d, const char *key, const GDVariant &val) {
    GDVariant kv = make_str_variant(key);
    GDExtensionVariantPtr slot = g_api.dict_op_index(&d, &kv);
    g_api.variant_destroy(slot);
    g_api.variant_new_copy(slot, &val);
    g_api.variant_destroy(&kv);
}

static void dict_set_move(GDDictionary &d, const char *key, GDVariant &val) {
    dict_set(d, key, val);
    g_api.variant_destroy(&val);
}

static bool dict_get_variant(const GDDictionary &d, const char *key, GDVariant &out) {
    GDVariant kv = make_str_variant(key);
    GDExtensionVariantPtr slot = g_api.dict_op_index_const(&d, &kv);
    g_api.variant_destroy(&kv);
    if (!slot) return false;
    g_api.variant_new_copy(&out, slot);
    return true;
}

static int64_t dict_get_int(const GDDictionary &d, const char *key, int64_t def = 0) {
    GDVariant v{};
    if (!dict_get_variant(d, key, v)) return def;
    int64_t res = def;
    if (g_api.variant_get_type(&v) == GDEXTENSION_VARIANT_TYPE_INT) {
        g_api.to_int(&res, &v);
    }
    g_api.variant_destroy(&v);
    return res;
}

static bool dict_get_bool(const GDDictionary &d, const char *key, bool def = false) {
    GDVariant v{};
    if (!dict_get_variant(d, key, v)) return def;
    bool res = def;
    if (g_api.variant_get_type(&v) == GDEXTENSION_VARIANT_TYPE_BOOL) {
        GDExtensionBool b = 0;
        g_api.to_bool(&b, &v);
        res = (b != 0);
    }
    g_api.variant_destroy(&v);
    return res;
}

static int64_t variant_packed_size(GDVariant &v) {
    GDVariant ret{};
    GDExtensionCallError err{};
    g_api.variant_call(&v, &g_api.sn_size, nullptr, 0, &ret, &err);
    int64_t sz = 0;
    if (g_api.variant_get_type(&ret) == GDEXTENSION_VARIANT_TYPE_INT) {
        g_api.to_int(&sz, &ret);
    }
    g_api.variant_destroy(&ret);
    return sz;
}

static void variant_packed_resize(GDVariant &v, int64_t new_size) {
    GDVariant arg = make_int_variant(new_size);
    const GDExtensionConstVariantPtr args[1] = {&arg};
    GDVariant ret{};
    GDExtensionCallError err{};
    g_api.variant_call(&v, &g_api.sn_resize, args, 1, &ret, &err);
    g_api.variant_destroy(&arg);
    g_api.variant_destroy(&ret);
}

static GDVariant make_pba_from_data(const uint8_t *src, size_t count) {
    GDPacked arr{};
    g_api.ctor_pba(&arr, nullptr);
    GDVariant v{};
    g_api.from_pba(&v, &arr);
    g_api.dtor_pba(&arr);
    if (count > 0) {
        variant_packed_resize(v, static_cast<int64_t>(count));
        GDPacked w{};
        g_api.to_pba(&w, &v);
        g_api.variant_destroy(&v);
        uint8_t *dst = g_api.pba_index(&w, 0);
        if (dst && src) std::memcpy(dst, src, count);
        g_api.from_pba(&v, &w);
        g_api.dtor_pba(&w);
    }
    return v;
}

static GDVariant make_pi32_from_data(const int32_t *src, size_t count) {
    GDPacked arr{};
    g_api.ctor_pi32(&arr, nullptr);
    GDVariant v{};
    g_api.from_pi32(&v, &arr);
    g_api.dtor_pi32(&arr);
    if (count > 0) {
        variant_packed_resize(v, static_cast<int64_t>(count));
        GDPacked w{};
        g_api.to_pi32(&w, &v);
        g_api.variant_destroy(&v);
        int32_t *dst = g_api.pi32_index(&w, 0);
        if (dst && src) std::memcpy(dst, src, count * sizeof(int32_t));
        g_api.from_pi32(&v, &w);
        g_api.dtor_pi32(&w);
    }
    return v;
}

static GDVariant make_pf32_from_data(const float *src, size_t count) {
    GDPacked arr{};
    g_api.ctor_pf32(&arr, nullptr);
    GDVariant v{};
    g_api.from_pf32(&v, &arr);
    g_api.dtor_pf32(&arr);
    if (count > 0) {
        variant_packed_resize(v, static_cast<int64_t>(count));
        GDPacked w{};
        g_api.to_pf32(&w, &v);
        g_api.variant_destroy(&v);
        float *dst = g_api.pf32_index(&w, 0);
        if (dst && src) std::memcpy(dst, src, count * sizeof(float));
        g_api.from_pf32(&v, &w);
        g_api.dtor_pf32(&w);
    }
    return v;
}

// ============================================================================
// Constantes y tablas de elementos (0..40 clásicos + 101..218 Tabla Periódica)
// ============================================================================

enum ElemID : uint8_t {
    E_EMPTY = 0, E_SAND = 1, E_STONE = 2, E_WATER = 3, E_WOOD = 4,
    E_FIRE = 5, E_SMOKE = 6, E_LAVA = 7, E_TNT = 8, E_ICE = 9,
    E_PLANT = 10, E_CLONE = 11, E_VOID = 12, E_ACID = 13, E_GLASS = 14,
    E_METAL = 15, E_SPARK = 16, E_OIL = 17, E_GUNPOWDER = 18, E_NITROGEN = 19,
    E_GPUMP = 20, E_MAGNET = 21, E_IRON_DUST = 22, E_PLUTONIUM = 23, E_NEUTRON = 24,
    E_GRAPHITE = 25, E_LASER = 26, E_PHOTON = 27, E_MIRROR = 28, E_BATTERY = 29,
    E_SWITCH = 30, E_LED = 31, E_SNOW = 32, E_FIREWORK = 33, E_ANT = 34,
    E_VIRUS = 35, E_CURE = 36, E_NOTE_BLOCK = 37, E_DELAY = 38, E_NOT_GATE = 39,
    E_CANNON = 40, E_EVENT_HORIZON = 41, E_LIGHT_BLOCK = 42,
    E_ANTI_VOID = 43, E_ROTARY_MOTOR = 44, E_STAR_CORE = 45,
    E_PLANET_CORE = 46, E_PLASMA = 47, E_THRUSTER = 48
};

static constexpr uint8_t CHEM_BASE = 100;
static constexpr uint8_t CHEM_MAX_Z = 118;
static constexpr uint8_t CUSTOM_MIN_Z = 119;
static constexpr uint8_t CUSTOM_MAX_Z = 155;
static constexpr int CUSTOM_SLOTS = 37;
static constexpr float AMBIENT_TEMP = 22.0f;

enum ChemFam : uint8_t {
    FAM_NONMETAL = 0, FAM_NOBLE = 1, FAM_ALKALI = 2, FAM_ALKALINE = 3,
    FAM_METALLOID = 4, FAM_HALOGEN = 5, FAM_POST_TRANS = 6, FAM_TRANSITION = 7,
    FAM_LANTHANIDE = 8, FAM_ACTINIDE = 9
};

enum ChemState : uint8_t { STATE_SOLID = 0, STATE_LIQUID = 1, STATE_GAS = 2 };

struct RGBA { float r, g, b, a; };

struct ChemEntry {
    uint8_t fam;
    uint8_t state;
    float melt_c;
};

// Exacto 1:1 con scripts/periodic_table.gd (Z=1..118, índice 0..117)
static constexpr ChemEntry CHEM_TABLE[118] = {
    {0,2,-259},{1,2,-272},{2,0,180},{3,0,1287},{4,0,2076},{0,0,3550},{0,2,-210},{0,2,-219},{5,2,-220},{1,2,-249},
    {2,0,98},{3,0,650},{6,0,660},{4,0,1414},{0,0,44},{0,0,115},{5,2,-101},{1,2,-189},{2,0,64},{3,0,842},
    {7,0,1541},{7,0,1668},{7,0,1910},{7,0,1907},{7,0,1246},{7,0,1538},{7,0,1495},{7,0,1455},{7,0,1085},{7,0,420},
    {6,0,30},{4,0,938},{4,0,817},{0,0,221},{5,1,-7},{1,2,-157},{2,0,39},{3,0,777},{7,0,1526},{7,0,1855},
    {7,0,2477},{7,0,2623},{7,0,2157},{7,0,2334},{7,0,1964},{7,0,1555},{7,0,962},{7,0,321},{6,0,157},{6,0,232},
    {4,0,631},{4,0,450},{5,0,114},{1,2,-112},{2,0,29},{3,0,727},{8,0,920},{8,0,795},{8,0,935},{8,0,1024},
    {8,0,1042},{8,0,1072},{8,0,826},{8,0,1312},{8,0,1356},{8,0,1407},{8,0,1461},{8,0,1529},{8,0,1545},{8,0,824},
    {8,0,1652},{7,0,2233},{7,0,3017},{7,0,3422},{7,0,3186},{7,0,3033},{7,0,2446},{7,0,1768},{7,0,1064},{7,1,-39},
    {6,0,304},{6,0,327},{6,0,271},{6,0,254},{5,0,302},{1,2,-71},{2,0,27},{3,0,700},{9,0,1050},{9,0,1750},
    {9,0,1568},{9,0,1132},{9,0,644},{9,0,640},{9,0,1176},{9,0,1345},{9,0,986},{9,0,900},{9,0,860},{9,0,1527},
    {9,0,827},{9,0,827},{9,0,1627},{7,0,2100},{7,0,2100},{7,0,2100},{7,0,2100},{7,0,2100},{7,0,2100},{7,0,2100},
    {7,0,2100},{7,1,10},{6,0,430},{6,0,70},{6,0,400},{6,0,400},{5,0,400},{1,0,50}
};

static constexpr RGBA FAMILY_COLORS[10] = {
    {0.26f, 0.76f, 0.42f, 1.0f}, {0.58f, 0.46f, 0.96f, 1.0f},
    {0.92f, 0.34f, 0.32f, 1.0f}, {0.94f, 0.60f, 0.24f, 1.0f},
    {0.24f, 0.72f, 0.72f, 1.0f}, {0.76f, 0.88f, 0.22f, 1.0f},
    {0.46f, 0.66f, 0.82f, 1.0f}, {0.64f, 0.68f, 0.76f, 1.0f},
    {0.84f, 0.50f, 0.76f, 1.0f}, {0.32f, 0.88f, 0.38f, 1.0f}
};

struct ClassicMeta {
    RGBA color;
    float variation;
    float default_temp;
    float conductivity;
    bool flammable;
    bool explosive;
    bool emissive;
    bool translucent;
    bool acid_proof;
    bool magnetic;
};

static constexpr ClassicMeta CLASSIC_META[49] = {
    {{0.25f,0.25f,0.28f,1.0f}, 0.00f,  22.0f, 0.05f, false, false, false, false, true,  false}, // 0 EMPTY
    {{0.92f,0.78f,0.42f,1.0f}, 0.08f,  22.0f, 0.14f, false, false, false, false, false, false}, // 1 SAND
    {{0.50f,0.53f,0.58f,1.0f}, 0.07f,  22.0f, 0.16f, false, false, false, false, false, false}, // 2 STONE
    {{0.18f,0.56f,0.92f,1.0f}, 0.05f,  20.0f, 0.25f, false, false, false, false, true,  false}, // 3 WATER
    {{0.49f,0.30f,0.16f,1.0f}, 0.07f,  22.0f, 0.08f, true,  false, false, false, false, false}, // 4 WOOD
    {{1.00f,0.42f,0.10f,1.0f}, 0.18f, 850.0f, 0.35f, false, false, true,  false, true,  false}, // 5 FIRE
    {{0.32f,0.34f,0.38f,1.0f}, 0.06f, 120.0f, 0.10f, false, false, false, false, true,  false}, // 6 SMOKE
    {{1.00f,0.28f,0.04f,1.0f}, 0.15f,1250.0f, 0.30f, false, false, true,  false, true,  false}, // 7 LAVA
    {{0.84f,0.14f,0.18f,1.0f}, 0.06f,  22.0f, 0.12f, false, true,  false, false, false, false}, // 8 TNT
    {{0.64f,0.89f,0.98f,1.0f}, 0.05f, -18.0f, 0.22f, false, false, false, false, false, false}, // 9 ICE
    {{0.22f,0.72f,0.28f,1.0f}, 0.10f,  22.0f, 0.10f, true,  false, false, false, false, false}, // 10 PLANT
    {{0.98f,0.84f,0.16f,1.0f}, 0.05f,  22.0f, 0.05f, false, false, true,  false, true,  false}, // 11 CLONE
    {{0.18f,0.04f,0.30f,1.0f}, 0.04f,  22.0f, 0.02f, false, false, true,  false, true,  false}, // 12 VOID
    {{0.42f,0.98f,0.18f,1.0f}, 0.10f,  35.0f, 0.20f, false, false, true,  false, true,  false}, // 13 ACID
    {{0.70f,0.92f,0.98f,0.36f},0.03f,  22.0f, 0.10f, false, false, false, true,  true,  false}, // 14 GLASS
    {{0.62f,0.67f,0.74f,1.0f}, 0.05f,  22.0f, 0.55f, false, false, false, false, false, false}, // 15 METAL
    {{1.00f,0.96f,0.35f,1.0f}, 0.12f,1600.0f, 0.40f, false, false, true,  false, true,  true }, // 16 SPARK
    {{0.28f,0.19f,0.11f,1.0f}, 0.05f,  22.0f, 0.14f, true,  false, false, false, false, false}, // 17 OIL
    {{0.22f,0.22f,0.25f,1.0f}, 0.06f,  22.0f, 0.12f, false, true,  false, false, false, false}, // 18 GUNPOWDER
    {{0.45f,0.84f,1.00f,1.0f}, 0.08f,-196.0f, 0.42f, false, false, true,  false, true,  false}, // 19 NITROGEN
    {{0.68f,0.28f,0.98f,1.0f}, 0.06f,  22.0f, 0.08f, false, false, true,  false, true,  false}, // 20 GPUMP
    {{0.92f,0.16f,0.42f,1.0f}, 0.04f,  22.0f, 0.35f, false, false, true,  false, true,  false}, // 21 MAGNET
    {{0.48f,0.50f,0.56f,1.0f}, 0.08f,  22.0f, 0.50f, false, false, false, false, false, true }, // 22 IRON_DUST
    {{0.28f,0.88f,0.34f,1.0f}, 0.10f,  65.0f, 0.35f, false, false, true,  false, true,  false}, // 23 PLUTONIUM
    {{0.55f,0.95f,1.00f,1.0f}, 0.10f, 180.0f, 0.10f, false, false, true,  false, true,  false}, // 24 NEUTRON
    {{0.20f,0.22f,0.28f,1.0f}, 0.04f,  22.0f, 0.40f, false, false, false, false, true,  false}, // 25 GRAPHITE
    {{0.96f,0.12f,0.28f,1.0f}, 0.04f,  30.0f, 0.20f, false, false, true,  false, true,  false}, // 26 LASER
    {{1.00f,0.22f,0.32f,1.0f}, 0.12f, 450.0f, 0.05f, false, false, true,  false, true,  false}, // 27 PHOTON
    {{0.84f,0.92f,1.00f,1.0f}, 0.02f,  22.0f, 0.25f, false, false, false, false, true,  false}, // 28 MIRROR
    {{0.74f,0.94f,0.18f,1.0f}, 0.04f,  28.0f, 0.30f, false, false, true,  false, true,  false}, // 29 BATTERY
    {{0.75f,0.42f,0.18f,1.0f}, 0.03f,  22.0f, 0.25f, false, false, false, false, true,  false}, // 30 SWITCH
    {{0.24f,0.28f,0.34f,1.0f}, 0.03f,  22.0f, 0.20f, false, false, false, false, true,  false}, // 31 LED
    {{0.92f,0.96f,1.00f,1.0f}, 0.04f,  -8.0f, 0.15f, false, false, false, false, false, false}, // 32 SNOW
    {{1.00f,0.32f,0.78f,1.0f}, 0.15f,  40.0f, 0.10f, false, false, true,  false, false, false}, // 33 FIREWORK
    {{0.95f,0.52f,0.12f,1.0f}, 0.08f,  25.0f, 0.10f, true,  false, true,  false, false, false}, // 34 ANT
    {{0.78f,0.12f,0.88f,1.0f}, 0.12f,  30.0f, 0.10f, true,  false, true,  false, false, false}, // 35 VIRUS
    {{0.16f,0.96f,0.82f,1.0f}, 0.06f,  22.0f, 0.20f, false, false, true,  false, true,  false}, // 36 CURE
    {{0.86f,0.36f,0.92f,1.0f}, 0.03f,  22.0f, 0.20f, false, false, false, false, true,  false}, // 37 NOTE_BLOCK
    {{0.28f,0.62f,0.88f,1.0f}, 0.03f,  22.0f, 0.20f, false, false, false, false, true,  false}, // 38 DELAY
    {{0.95f,0.48f,0.18f,1.0f}, 0.03f,  22.0f, 0.20f, false, false, false, false, true,  false}, // 39 NOT_GATE
    {{0.26f,0.28f,0.36f,1.0f}, 0.03f,  22.0f, 0.30f, false, false, false, false, true,  false}, // 40 CANNON
    {{0.02f,0.01f,0.04f,1.0f}, 0.01f,-260.0f, 0.01f, false, false, false, false, true,  false}, // 41 EVENT_HORIZON
    {{1.00f,0.88f,0.48f,1.0f}, 0.10f, 220.0f, 0.05f, false, false, true,  false, true,  false}, // 42 LIGHT_BLOCK
    {{0.88f,0.96f,1.00f,1.0f}, 0.06f,-180.0f, 0.05f, false, false, true,  false, true,  false}, // 43 ANTI_VOID
    {{0.24f,0.78f,0.92f,1.0f}, 0.04f,  25.0f, 0.35f, false, false, false, false, true,  false}, // 44 ROTARY_MOTOR
    {{1.00f,0.92f,0.42f,1.0f}, 0.12f,2800.0f, 0.45f, false, false, true,  false, true,  false}, // 45 STAR_CORE
    {{0.22f,0.68f,0.94f,1.0f}, 0.06f,  25.0f, 0.25f, false, false, true,  false, true,  false}, // 46 PLANET_CORE
    {{0.72f,0.28f,1.00f,1.0f}, 0.18f,2400.0f, 0.65f, false, false, true,  false, true,  true }, // 47 PLASMA
    {{0.88f,0.36f,0.16f,1.0f}, 0.05f,  45.0f, 0.30f, false, false, false, false, true,  false}, // 48 THRUSTER
};

struct LUT256 {
    float conductivity[256];
    float default_temp[256];
    RGBA chem_base_color[119]; // 1..118
    RGBA custom_color[CUSTOM_SLOTS];
    uint8_t custom_state[CUSTOM_SLOTS];
    uint8_t custom_flags[CUSTOM_SLOTS]; // bit0=emiss,1=expl,2=flam,3=radio,4=cond,5=mag,6=acid_proof,7=corrosive
    float custom_melt[CUSTOM_SLOTS];
    bool flammable[256];
    bool explosive[256];
    bool acid_proof[256];
    bool magnetic[256];
    bool emissive_base[256];
    bool translucent[256];
    bool mobile[256];

    LUT256() {
        for (int i = 0; i < 256; ++i) {
            conductivity[i] = 0.10f;
            default_temp[i] = AMBIENT_TEMP;
            flammable[i] = explosive[i] = acid_proof[i] = magnetic[i] = false;
            emissive_base[i] = translucent[i] = mobile[i] = false;
        }
        for (int i = 0; i <= 48; ++i) {
            const auto &m = CLASSIC_META[i];
            conductivity[i] = m.conductivity;
            default_temp[i] = m.default_temp;
            flammable[i] = m.flammable;
            explosive[i] = m.explosive;
            acid_proof[i] = m.acid_proof;
            magnetic[i] = m.magnetic;
            emissive_base[i] = m.emissive;
            translucent[i] = m.translucent;
        }
        for (int s = 0; s < CUSTOM_SLOTS; ++s) {
            custom_state[s] = 1;
            custom_flags[s] = 1;
            custom_color[s] = {0.82f, 0.42f, 1.0f, 1.0f};
            custom_melt[s] = 1200.0f;
            emissive_base[CHEM_BASE + CUSTOM_MIN_Z + s] = true;
        }
        const uint8_t mob[] = {
            E_SAND, E_SNOW, E_WATER, E_OIL, E_LAVA, E_ACID, E_GUNPOWDER,
            E_NITROGEN, E_IRON_DUST, E_PLUTONIUM, E_CURE, E_FIRE, E_SMOKE, E_SPARK,
            E_NEUTRON, E_PHOTON, E_FIREWORK, E_ANT, E_PLASMA
        };
        for (uint8_t id : mob) mobile[id] = true;

        for (int z = 1; z <= 118; ++z) {
            int id = CHEM_BASE + z;
            uint8_t fam = CHEM_TABLE[z - 1].fam;
            bool radio = (z >= 84 || z == 43 || z == 61);
            bool cond_m = (fam == FAM_TRANSITION || fam == FAM_POST_TRANS || fam == FAM_ALKALI ||
                           fam == FAM_ALKALINE || fam == FAM_LANTHANIDE || fam == FAM_ACTINIDE);
            conductivity[id] = cond_m ? 0.55f : 0.14f;
            default_temp[id] = radio ? 65.0f : AMBIENT_TEMP;
            flammable[id] = (z == 1 || z == 12 || z == 15 || z == 16 || fam == FAM_ALKALI);
            explosive[id] = (z == 1 || z == 19 || z == 37 || z == 55 || z == 87);
            acid_proof[id] = (z == 6 || z == 77 || z == 78 || z == 79 || fam == FAM_NOBLE || fam == FAM_HALOGEN);
            magnetic[id] = (z == 26 || z == 27 || z == 28 || z == 60 || z == 64);
            emissive_base[id] = radio;
            chem_base_color[z] = FAMILY_COLORS[fam < 10 ? fam : 0];
        }
        chem_base_color[1]  = {0.86f, 0.94f, 1.00f, 1.0f};
        chem_base_color[2]  = {1.00f, 0.86f, 0.92f, 1.0f};
        chem_base_color[6]  = {0.16f, 0.17f, 0.20f, 1.0f};
        chem_base_color[8]  = {0.42f, 0.78f, 1.00f, 1.0f};
        chem_base_color[10] = {1.00f, 0.36f, 0.16f, 1.0f};
        chem_base_color[11] = {0.82f, 0.84f, 0.88f, 1.0f};
        chem_base_color[15] = {0.96f, 0.92f, 0.65f, 1.0f};
        chem_base_color[16] = {0.95f, 0.90f, 0.18f, 1.0f};
        chem_base_color[17] = {0.68f, 0.94f, 0.28f, 1.0f};
        chem_base_color[26] = {0.54f, 0.56f, 0.62f, 1.0f};
        chem_base_color[29] = {0.82f, 0.45f, 0.24f, 1.0f};
        chem_base_color[31] = {0.76f, 0.82f, 0.90f, 1.0f};
        chem_base_color[35] = {0.58f, 0.16f, 0.12f, 1.0f};
        chem_base_color[47] = {0.88f, 0.90f, 0.94f, 1.0f};
        chem_base_color[74] = {0.36f, 0.38f, 0.44f, 1.0f};
        chem_base_color[79] = {0.98f, 0.80f, 0.18f, 1.0f};
        chem_base_color[80] = {0.80f, 0.84f, 0.90f, 1.0f};
        chem_base_color[82] = {0.38f, 0.40f, 0.48f, 1.0f};
        chem_base_color[92] = {0.26f, 0.92f, 0.32f, 1.0f};
        chem_base_color[94] = {0.22f, 0.98f, 0.50f, 1.0f};
    }
};

static LUT256 g_lut;

static inline bool is_chem(uint8_t mat) { return mat > CHEM_BASE && mat <= CHEM_BASE + CHEM_MAX_Z; }
static inline bool is_custom(uint8_t mat) { return mat >= CHEM_BASE + CUSTOM_MIN_Z; }
static inline int chem_z(uint8_t mat) { return int(mat) - CHEM_BASE; }
static inline int custom_slot(uint8_t mat) { return int(mat) - (CHEM_BASE + CUSTOM_MIN_Z); }
static inline bool is_special_block(uint8_t mat) {
    return mat == E_CLONE || mat == E_GPUMP || mat == E_MAGNET || mat == E_BATTERY ||
           mat == E_SWITCH || mat == E_LED || mat == E_LASER || mat == E_MIRROR ||
           mat == E_CANNON || mat == E_NOTE_BLOCK || mat == E_DELAY || mat == E_NOT_GATE ||
           mat == E_ROTARY_MOTOR || mat == E_THRUSTER || mat == E_PLANET_CORE;
}
static inline bool is_blackhole_part(uint8_t mat) {
    return mat == E_VOID || mat == E_ANTI_VOID || mat == E_EVENT_HORIZON || mat == E_LIGHT_BLOCK;
}
static inline int fusion_next_z(uint8_t mat) {
    if (is_custom(mat)) {
        int cz = chem_z(mat);
        return cz < CUSTOM_MAX_Z ? (cz + 1) : CUSTOM_MAX_Z;
    }
    if (is_chem(mat)) return chem_z(mat) + 1;
    switch (mat) {
        case E_SAND: case E_GLASS: case E_LAVA: return 15;
        case E_WATER: case E_ICE: case E_SNOW: return 9;
        case E_WOOD: case E_PLANT: case E_OIL: case E_GRAPHITE: return 7;
        case E_STONE: return 21;
        case E_IRON_DUST: case E_METAL: return 27;
        case E_NITROGEN: case E_TNT: return 8;
        case E_GUNPOWDER: return 17;
        case E_ACID: return 18;
        case E_PLUTONIUM: return 95;
        default: return 2;
    }
}
static void sync_custom_luts(const GDDictionary &params) {
    GDVariant vs{}, vf{}, vc{}, vm{};
    if (!dict_get_variant(params, "custom_states", vs)) return;
    bool ok_f = dict_get_variant(params, "custom_flags", vf);
    bool ok_c = dict_get_variant(params, "custom_colors", vc);
    bool ok_m = dict_get_variant(params, "custom_melts", vm);
    if (ok_f && ok_c && ok_m &&
        g_api.variant_get_type(&vs) == GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY &&
        g_api.variant_get_type(&vf) == GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY &&
        g_api.variant_get_type(&vc) == GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY &&
        g_api.variant_get_type(&vm) == GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY) {
        int64_t ns = variant_packed_size(vs);
        int64_t nf = variant_packed_size(vf);
        int64_t nc = variant_packed_size(vc);
        int64_t nm = variant_packed_size(vm);
        if (ns >= CUSTOM_SLOTS && nf >= CUSTOM_SLOTS && nc >= CUSTOM_SLOTS * 3 && nm >= CUSTOM_SLOTS) {
            GDPacked ps{}, pf{}, pc{}, pm{};
            g_api.to_pba(&ps, &vs); g_api.to_pba(&pf, &vf);
            g_api.to_pf32(&pc, &vc); g_api.to_pf32(&pm, &vm);
            const uint8_t *st = g_api.pba_index_const(&ps, 0);
            const uint8_t *fl = g_api.pba_index_const(&pf, 0);
            const float *co = g_api.pf32_index_const(&pc, 0);
            const float *me = g_api.pf32_index_const(&pm, 0);
            for (int s = 0; s < CUSTOM_SLOTS; ++s) {
                int id = CHEM_BASE + CUSTOM_MIN_Z + s;
                uint8_t f = fl[s];
                g_lut.custom_state[s] = st[s];
                g_lut.custom_flags[s] = f;
                g_lut.custom_color[s] = {co[s * 3], co[s * 3 + 1], co[s * 3 + 2], 1.0f};
                g_lut.custom_melt[s] = me[s];
                g_lut.emissive_base[id] = ((f & 1) != 0) || ((f & 8) != 0);
                g_lut.explosive[id]     = (f & 2) != 0;
                g_lut.flammable[id]     = (f & 4) != 0;
                g_lut.conductivity[id]  = ((f & 16) != 0) ? 0.55f : 0.14f;
                g_lut.magnetic[id]      = (f & 32) != 0;
                g_lut.acid_proof[id]    = (f & 64) != 0;
                g_lut.default_temp[id]  = ((f & 8) != 0) ? 65.0f : AMBIENT_TEMP;
            }
            g_api.dtor_pba(&ps); g_api.dtor_pba(&pf);
            g_api.dtor_pf32(&pc); g_api.dtor_pf32(&pm);
        }
    }
    g_api.variant_destroy(&vs);
    if (ok_f) g_api.variant_destroy(&vf);
    if (ok_c) g_api.variant_destroy(&vc);
    if (ok_m) g_api.variant_destroy(&vm);
}
static inline bool is_radioactive_z(int z) { return z >= 84 || z == 43 || z == 61; }
static inline bool is_conductive_z(int z) {
    uint8_t fam = CHEM_TABLE[z - 1].fam;
    return fam == FAM_TRANSITION || fam == FAM_POST_TRANS || fam == FAM_ALKALI ||
           fam == FAM_ALKALINE || fam == FAM_LANTHANIDE || fam == FAM_ACTINIDE;
}

static inline float clampf_fast(float v, float lo, float hi) {
    return v < lo ? lo : (v > hi ? hi : v);
}

static inline RGBA lerp_rgba(const RGBA &a, const RGBA &b, float t) {
    return {a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t};
}

static inline RGBA from_hsv(float h, float s, float v) {
    h = h - std::floor(h);
    float c = v * s;
    float h6 = h * 6.0f;
    float x = c * (1.0f - std::fabs(std::fmod(h6, 2.0f) - 1.0f));
    float m = v - c;
    float r = 0, g = 0, b = 0;
    if (h6 < 1.0f)      { r = c; g = x; b = 0; }
    else if (h6 < 2.0f) { r = x; g = c; b = 0; }
    else if (h6 < 3.0f) { r = 0; g = c; b = x; }
    else if (h6 < 4.0f) { r = 0; g = x; b = c; }
    else if (h6 < 5.0f) { r = x; g = 0; b = c; }
    else                { r = c; g = 0; b = x; }
    return {r + m, g + m, b + m, 1.0f};
}

static inline RGBA get_thermal_color(float temp_c) {
    if (temp_c <= -100.0f) {
        float t = clampf_fast((temp_c + 250.0f) / 150.0f, 0.0f, 1.0f);
        return lerp_rgba({0.05f, 0.08f, 0.38f, 1.0f}, {0.08f, 0.38f, 0.92f, 1.0f}, t);
    }
    if (temp_c <= 0.0f) {
        float t = clampf_fast((temp_c + 100.0f) / 100.0f, 0.0f, 1.0f);
        return lerp_rgba({0.08f, 0.38f, 0.92f, 1.0f}, {0.10f, 0.85f, 0.95f, 1.0f}, t);
    }
    if (temp_c <= 50.0f) {
        float t = clampf_fast(temp_c / 50.0f, 0.0f, 1.0f);
        return lerp_rgba({0.10f, 0.85f, 0.95f, 1.0f}, {0.18f, 0.78f, 0.34f, 1.0f}, t);
    }
    if (temp_c <= 350.0f) {
        float t = clampf_fast((temp_c - 50.0f) / 300.0f, 0.0f, 1.0f);
        return lerp_rgba({0.18f, 0.78f, 0.34f, 1.0f}, {1.00f, 0.88f, 0.14f, 1.0f}, t);
    }
    if (temp_c <= 950.0f) {
        float t = clampf_fast((temp_c - 350.0f) / 600.0f, 0.0f, 1.0f);
        return lerp_rgba({1.00f, 0.88f, 0.14f, 1.0f}, {1.00f, 0.18f, 0.06f, 1.0f}, t);
    }
    float t_hi = clampf_fast((temp_c - 950.0f) / 850.0f, 0.0f, 1.0f);
    return lerp_rgba({1.00f, 0.18f, 0.06f, 1.0f}, {1.00f, 0.98f, 0.92f, 1.0f}, t_hi);
}

static inline bool is_emissive_cell(uint8_t mat, uint8_t aux, float temp_c, bool is_anti = false) {
    if (is_anti && mat != E_EMPTY) return true;
    if (mat == E_EVENT_HORIZON && aux == 1) return true;
    if (g_lut.emissive_base[mat]) return true;
    if (is_custom(mat)) {
        int s = custom_slot(mat);
        if (aux >= 4 && (g_lut.custom_flags[s] & 16) != 0) return true;
        return temp_c > 650.0f;
    }
    if (is_chem(mat)) {
        int z = chem_z(mat);
        if (aux > 0) {
            if (CHEM_TABLE[z - 1].fam == FAM_NOBLE) return true;
            if (aux >= 4 && is_conductive_z(z)) return true;
        }
        return temp_c > 650.0f;
    }
    if (mat == E_METAL && aux >= 4) return true;
    if (mat == E_SWITCH && aux >= 1) return true;
    if (mat == E_LED && aux > 0) return true;
    if (mat == E_NOTE_BLOCK && aux >= 8) return true;
    if (mat == E_DELAY && aux > 0) return true;
    if (mat == E_NOT_GATE && aux == 0) return true;
    if (temp_c > 650.0f && !g_lut.translucent[mat]) return true;
    return false;
}

static inline RGBA get_anti_color(const RGBA &b) {
    RGBA inv = {
        clampf_fast(1.0f - b.r * 0.82f, 0.14f, 1.0f),
        clampf_fast(1.0f - b.g * 0.85f, 0.10f, 1.0f),
        clampf_fast(1.0f - b.b * 0.70f + 0.18f, 0.25f, 1.0f),
        b.a
    };
    return lerp_rgba(inv, {0.88f, 0.22f, 1.0f, b.a}, 0.28f);
}

static inline RGBA get_voxel_color(uint8_t mat, uint8_t seed_byte, uint8_t aux, float temp_c, bool is_anti = false) {
    if (is_anti && mat != E_EMPTY && !is_blackhole_part(mat)) {
        return get_anti_color(get_voxel_color(mat, seed_byte, aux, temp_c, false));
    }
    if (is_custom(mat)) {
        int s = custom_slot(mat);
        RGBA base_c = ((g_lut.custom_flags[s] & 16) != 0 && aux >= 4) ? RGBA{1.0f, 0.94f, 0.35f, 1.0f} : g_lut.custom_color[s];
        float off_c = (float(seed_byte) * (2.0f / 255.0f) - 1.0f) * 0.06f;
        RGBA c = {
            clampf_fast(base_c.r + off_c, 0.0f, 1.0f),
            clampf_fast(base_c.g + off_c, 0.0f, 1.0f),
            clampf_fast(base_c.b + off_c, 0.0f, 1.0f),
            1.0f
        };
        if (temp_c > 450.0f) {
            c = lerp_rgba(c, {1.0f, 0.32f, 0.06f, 1.0f}, clampf_fast((temp_c - 450.0f) / 900.0f, 0.0f, 0.65f));
        }
        return c;
    }
    if (is_chem(mat)) {
        int z = chem_z(mat);
        uint8_t fam = CHEM_TABLE[z - 1].fam;
        RGBA base_c;
        if (fam == FAM_NOBLE && aux > 0) {
            switch (z) {
                case 2:  base_c = {1.00f, 0.72f, 0.85f, 1.0f}; break;
                case 10: base_c = {1.00f, 0.28f, 0.08f, 1.0f}; break;
                case 18: base_c = {0.65f, 0.35f, 1.00f, 1.0f}; break;
                case 36: base_c = {0.75f, 0.92f, 1.00f, 1.0f}; break;
                case 54: base_c = {0.32f, 0.62f, 1.00f, 1.0f}; break;
                default: base_c = {0.85f, 0.45f, 1.00f, 1.0f}; break;
            }
        } else if (is_conductive_z(z) && aux >= 4) {
            base_c = {1.00f, 0.94f, 0.35f, 1.0f};
        } else {
            base_c = g_lut.chem_base_color[z];
        }
        float off_c = (float(seed_byte) * (2.0f / 255.0f) - 1.0f) * 0.05f;
        RGBA c = {
            clampf_fast(base_c.r + off_c, 0.0f, 1.0f),
            clampf_fast(base_c.g + off_c, 0.0f, 1.0f),
            clampf_fast(base_c.b + off_c, 0.0f, 1.0f),
            1.0f
        };
        if (temp_c > 450.0f && !is_radioactive_z(z)) {
            c = lerp_rgba(c, {1.0f, 0.32f, 0.06f, 1.0f}, clampf_fast((temp_c - 450.0f) / 900.0f, 0.0f, 0.75f));
        }
        return c;
    }

    const ClassicMeta &info = (mat <= 48) ? CLASSIC_META[mat] : CLASSIC_META[0];
    RGBA base = info.color;

    if (mat == E_METAL && aux >= 4) return {1.0f, 0.94f, 0.35f, 1.0f};
    if (mat == E_METAL && aux > 0) return {0.75f, 0.78f, 0.62f, 1.0f};
    if (mat == E_SWITCH) return aux >= 1 ? RGBA{0.22f, 0.95f, 0.45f, 1.0f} : base;
    if (mat == E_LED) return aux > 0 ? from_hsv(float(seed_byte) / 255.0f, 0.88f, 1.0f) : base;
    if (mat == E_SPARK && aux > 0) return from_hsv(float(aux) / 255.0f, 0.92f, 1.0f);
    if (mat == E_NOTE_BLOCK) return from_hsv(float(aux & 7) / 8.0f, 0.80f, aux >= 8 ? 1.0f : 0.72f);
    if (mat == E_DELAY) return aux > 0 ? RGBA{0.25f, 0.95f, 1.0f, 1.0f} : base;
    if (mat == E_NOT_GATE) return aux == 0 ? RGBA{1.0f, 0.65f, 0.22f, 1.0f} : RGBA{0.32f, 0.22f, 0.18f, 1.0f};
    if (mat == E_VOID) {
        int lv = aux < 1 ? 1 : (aux > 6 ? 6 : aux);
        return {0.18f + lv * 0.08f, 0.04f + lv * 0.03f, 0.30f + lv * 0.10f, 1.0f};
    }
    if (mat == E_EVENT_HORIZON && aux == 1) return {0.88f, 0.95f, 1.0f, 1.0f};
    if (mat == E_LIGHT_BLOCK) {
        if (aux == 3) return lerp_rgba({0.24f, 0.72f, 1.0f, 1.0f}, {0.85f, 0.35f, 1.0f, 1.0f}, float(seed_byte) / 255.0f);
        if (aux == 2) return {1.0f, 0.97f, 0.86f, 1.0f};
        if (aux == 1) return lerp_rgba({1.0f, 0.52f, 0.12f, 1.0f}, {1.0f, 0.94f, 0.66f, 1.0f}, float(seed_byte) / 255.0f);
        return {1.0f, 0.92f, 0.62f, 1.0f};
    }
    if (mat == E_ROTARY_MOTOR) {
        int ax = aux % 3;
        if (ax == 1) return {0.22f, 0.92f, 0.65f, 1.0f};
        if (ax == 2) return {0.96f, 0.64f, 0.22f, 1.0f};
        return base;
    }
    if (mat == E_PLASMA) return lerp_rgba({0.58f, 0.18f, 1.0f, 1.0f}, {0.24f, 0.92f, 1.0f, 1.0f}, float(seed_byte) / 255.0f);
    if (mat == E_STAR_CORE) return lerp_rgba({1.0f, 0.68f, 0.16f, 1.0f}, {1.0f, 0.98f, 0.86f, 1.0f}, float(seed_byte) / 255.0f);
    if (mat == E_GPUMP) {
        if (aux == 1) return {0.14f, 0.88f, 0.96f, 1.0f};
        if (aux == 2) return {0.98f, 0.36f, 0.84f, 1.0f};
        if (aux == 3) return {0.98f, 0.72f, 0.18f, 1.0f};
        return base;
    }
    if (mat == E_MAGNET) return aux == 1 ? RGBA{0.18f, 0.54f, 1.0f, 1.0f} : base;
    if (mat == E_CLONE && aux != E_EMPTY) {
        if (aux <= 48) return lerp_rgba(base, CLASSIC_META[aux].color, 0.42f);
        if (is_chem(aux)) return lerp_rgba(base, g_lut.chem_base_color[chem_z(aux)], 0.48f);
        if (is_custom(aux)) return lerp_rgba(base, g_lut.custom_color[custom_slot(aux)], 0.48f);
    }
    if (mat == E_FIREWORK) return from_hsv(float(seed_byte) / 255.0f, 0.90f, 1.0f);

    RGBA col = base;
    if (info.variation > 0.0f) {
        float offset = (float(seed_byte) * (2.0f / 255.0f) - 1.0f) * info.variation;
        if (mat == E_FIRE) {
            col = {clampf_fast(base.r + offset * 0.4f, 0.75f, 1.0f),
                   clampf_fast(base.g + offset * 1.4f, 0.14f, 0.90f),
                   clampf_fast(base.b + offset * 0.3f, 0.02f, 0.25f), 1.0f};
        } else if (mat == E_LAVA) {
            col = {clampf_fast(base.r + offset * 0.3f, 0.85f, 1.0f),
                   clampf_fast(base.g + offset * 1.6f, 0.10f, 0.68f),
                   clampf_fast(base.b + offset * 0.2f, 0.00f, 0.12f), 1.0f};
        } else if (mat == E_GLASS) {
            col = {clampf_fast(base.r + offset, 0.5f, 1.0f),
                   clampf_fast(base.g + offset, 0.7f, 1.0f),
                   clampf_fast(base.b + offset, 0.8f, 1.0f), base.a};
        } else {
            col = {clampf_fast(base.r + offset, 0.0f, 1.0f),
                   clampf_fast(base.g + offset, 0.0f, 1.0f),
                   clampf_fast(base.b + offset, 0.0f, 1.0f), 1.0f};
        }
    }

    if (temp_c > 450.0f && !info.emissive && !info.translucent) {
        float glow_t = clampf_fast((temp_c - 450.0f) / 900.0f, 0.0f, 0.75f);
        col = lerp_rgba(col, {1.0f, 0.32f, 0.06f, 1.0f}, glow_t);
    }
    return col;
}

// Fast xorshift64* PRNG (thread-safe per worker)
struct FastRNG {
    uint64_t s;
    explicit FastRNG(uint64_t seed) : s(seed ? seed : 0x9E3779B97F4A7C15ULL) {}
    inline uint32_t next_u32() {
        uint64_t x = s;
        x ^= x >> 12;
        x ^= x << 25;
        x ^= x >> 27;
        s = x;
        return static_cast<uint32_t>((x * 0x2545F4914F6CDD1DULL) >> 32);
    }
    inline float next_f() { return float(next_u32() >> 8) * (1.0f / 16777216.0f); }
    inline int range(int lo, int hi) { return lo + int(next_u32() % uint32_t(hi - lo + 1)); }
};

static constexpr int HDIRS[4][2] = {{1,0},{-1,0},{0,1},{0,-1}};
static constexpr int DDIRS[8][2] = {{1,0},{-1,0},{0,1},{0,-1},{1,1},{1,-1},{-1,1},{-1,-1}};
static constexpr int DIR6[6][3]  = {{1,0,0},{-1,0,0},{0,1,0},{0,-1,0},{0,0,1},{0,0,-1}};

// ============================================================================
// Clase aceleradora principal: NativeVoxelAccel
// ============================================================================

struct PendingExp { int x, y, z, r; };

struct TickEvents {
    bool dirty = false;
    int sfx_mask = 0;   // bit0=boom, bit1=pop, bit2=sizzle
    int notes_mask = 0; // bits 0..7
    int m_cryo = 0;
    int m_glass = 0;
    int m_electric_boom = 0;
    int m_night_leds = 0;
    int m_nuclear = 0;
    int m_laser = 0;
    int m_gravity = 0;
    int m_magnet = 0;
    int m_antimatter = 0;
    int m_star = 0;
    int m_tokamak = 0;
    int codex_mask = 0; // bit0=bh_fusion,1=anti_bh,2=rotary,3=supernova,4=planet,5=rocket,6=h2_o2,7=new_particle
    float exp_intensity = 0.0f;
    std::vector<PendingExp> exps;
    std::vector<int32_t> discovered_z;

    void merge(const TickEvents &o) {
        dirty = dirty || o.dirty;
        sfx_mask |= o.sfx_mask;
        notes_mask |= o.notes_mask;
        m_cryo += o.m_cryo;
        m_glass += o.m_glass;
        m_electric_boom += o.m_electric_boom;
        m_night_leds += o.m_night_leds;
        m_nuclear += o.m_nuclear;
        m_laser += o.m_laser;
        m_gravity += o.m_gravity;
        m_magnet += o.m_magnet;
        m_antimatter += o.m_antimatter;
        m_star += o.m_star;
        m_tokamak += o.m_tokamak;
        codex_mask |= o.codex_mask;
        if (o.exp_intensity > exp_intensity) exp_intensity = o.exp_intensity;
        for (const auto &e : o.exps) {
            if (exps.size() < 28) exps.push_back(e);
        }
        for (int32_t dz : o.discovered_z) {
            if (std::find(discovered_z.begin(), discovered_z.end(), dz) == discovered_z.end())
                discovered_z.push_back(dz);
        }
    }
};

class NativeVoxelAccel {
public:
    std::vector<uint8_t> updated;
    std::vector<float> temp_next;
    std::vector<float> out_opaque;
    std::vector<float> out_emissive;
    std::vector<float> out_glass;
    uint64_t rng_counter = 1;

    // Contexto de un tick (punteros directos a los buffers)
    struct SimCtx {
        int sx, sy, sz, stride_y, total;
        int tick_counter;
        int gravity_dir;
        int voxel_count;
        bool reactions_enabled;
        bool thermal_view;
        bool night_mode;
        uint8_t *grid;
        uint8_t *seed;
        uint8_t *life;
        uint8_t *aux;
        float *temp;
        uint8_t *matter_flags;
        uint8_t *layer_active;
        uint8_t *updated;
        int32_t *bh_stomach;

        inline void record_bh_eaten(uint8_t mat) const {
            if (bh_stomach && mat > 0 && !is_blackhole_part(mat)) {
                #pragma omp atomic
                bh_stomach[mat] += 1;
            }
        }

        inline int idx(int x, int y, int z) const { return x + z * sx + y * stride_y; }
        inline bool in_bounds(int x, int y, int z) const {
            return (unsigned)x < (unsigned)sx && (unsigned)y < (unsigned)sy && (unsigned)z < (unsigned)sz;
        }
        inline void mark_layer_near(int y) const {
            if (y > 0) layer_active[y - 1] = 1;
            if (y >= 0 && y < sy) layer_active[y] = 1;
            if (y + 1 < sy) layer_active[y + 1] = 1;
        }
        inline void set_voxel(int x, int y, int z, uint8_t mat, int aux_val, FastRNG &rng, TickEvents &ev, bool is_anti = false) const {
            if (!in_bounds(x, y, z)) return;
            int i = idx(x, y, z);
            grid[i] = mat;
            seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
            temp[i] = g_lut.default_temp[mat];
            if (matter_flags) matter_flags[i] = (is_anti && mat != E_EMPTY && !is_blackhole_part(mat)) ? 1 : 0;
            if (aux_val >= 0) aux[i] = static_cast<uint8_t>(aux_val);
            else if (mat == E_SWITCH) aux[i] = 1;
            else if (mat == E_NEUTRON) aux[i] = static_cast<uint8_t>(rng.next_u32() % 6);
            else if (mat == E_ANT) aux[i] = static_cast<uint8_t>(rng.next_u32() & 3);
            else if (mat == E_NOTE_BLOCK) aux[i] = static_cast<uint8_t>(rng.next_u32() & 7);
            else if (mat == E_VOID || mat == E_ANTI_VOID) aux[i] = 1;
            else if (mat == E_THRUSTER) aux[i] = 2;
            else aux[i] = 0;

            switch (mat) {
                case E_FIRE:     life[i] = static_cast<uint8_t>(rng.range(16, 36)); break;
                case E_SMOKE:    life[i] = static_cast<uint8_t>(rng.range(26, 56)); break;
                case E_SPARK:    life[i] = static_cast<uint8_t>(rng.range(8, 16)); break;
                case E_NITROGEN: life[i] = static_cast<uint8_t>(rng.range(65, 135)); break;
                case E_NEUTRON:  life[i] = static_cast<uint8_t>(rng.range(36, 72)); break;
                case E_PHOTON:   life[i] = 48; break;
                case E_FIREWORK: life[i] = static_cast<uint8_t>(rng.range(14, 24)); break;
                case E_VOID:
                case E_ANTI_VOID: life[i] = 180; break;
                case E_STAR_CORE: life[i] = 220; break;
                case E_PLASMA:   life[i] = static_cast<uint8_t>(rng.range(40, 85)); break;
                case E_EVENT_HORIZON: life[i] = 6; break;
                default:         life[i] = 0; break;
            }
            mark_layer_near(y);
            ev.dirty = true;
        }
        inline void move_cell(int from_i, int to_i, int to_y, TickEvents &ev) const {
            grid[to_i] = grid[from_i];
            seed[to_i] = seed[from_i];
            life[to_i] = life[from_i];
            aux[to_i] = aux[from_i];
            temp[to_i] = temp[from_i];
            if (matter_flags) { matter_flags[to_i] = matter_flags[from_i]; matter_flags[from_i] = 0; }
            grid[from_i] = E_EMPTY;
            life[from_i] = 0;
            aux[from_i] = 0;
            temp[from_i] = AMBIENT_TEMP;
            updated[to_i] = 1;
            if (to_y >= 0) mark_layer_near(to_y);
            ev.dirty = true;
        }
        inline void swap_cells(int i1, int i2, TickEvents &ev) const {
            std::swap(grid[i1], grid[i2]);
            std::swap(seed[i1], seed[i2]);
            std::swap(life[i1], life[i2]);
            std::swap(aux[i1], aux[i2]);
            std::swap(temp[i1], temp[i2]);
            if (matter_flags) std::swap(matter_flags[i1], matter_flags[i2]);
            updated[i1] = 1;
            updated[i2] = 1;
            ev.dirty = true;
        }
    };

    static inline void queue_exp(TickEvents &ev, int x, int y, int z, int r) {
        if (ev.exps.size() < 28) ev.exps.push_back({x, y, z, r});
    }

    static inline bool is_mobile_cell(const SimCtx &c, uint8_t mat, int idx_cell) {
        if (mat <= 48) return g_lut.mobile[mat];
        if (is_custom(mat)) {
            int s = custom_slot(mat);
            if (g_lut.custom_state[s] != 0) return true;
            return c.reactions_enabled && c.temp[idx_cell] >= g_lut.custom_melt[s];
        }
        if (is_chem(mat)) {
            int z = chem_z(mat);
            uint8_t st = CHEM_TABLE[z - 1].state;
            if (st == STATE_GAS || st == STATE_LIQUID || z == 15 || z == 16) return true;
            return c.reactions_enabled && c.temp[idx_cell] >= CHEM_TABLE[z - 1].melt_c;
        }
        return false;
    }

    static inline bool is_void_indestructible(uint8_t mat) {
        return mat == E_EMPTY || is_blackhole_part(mat) || is_special_block(mat);
    }

    static inline bool is_powder_sinkable(uint8_t mat) {
        if (mat == E_WATER || mat == E_OIL || mat == E_SMOKE || mat == E_LAVA ||
            mat == E_ACID || mat == E_NITROGEN || mat == E_CURE || mat == E_FIRE) return true;
        if (is_custom(mat)) {
            uint8_t st = g_lut.custom_state[custom_slot(mat)];
            return st == 2 || st == 3;
        }
        if (is_chem(mat)) return CHEM_TABLE[chem_z(mat) - 1].state == STATE_GAS;
        return false;
    }

    static bool pull_cell_step(const SimCtx &c, int pi, int px, int py, int pz,
                               int sx_s, int sy_s, int sz_s, bool absorb_void, TickEvents &ev) {
        auto try_target = [&](int tx, int ty, int tz) -> bool {
            if (!c.in_bounds(tx, ty, tz)) return false;
            int ti = c.idx(tx, ty, tz);
            uint8_t tmat = c.grid[ti];
            if (tmat == E_EMPTY || (absorb_void && tmat == E_LIGHT_BLOCK && c.aux[ti] >= 1)) {
                c.move_cell(pi, ti, ty, ev);
                return true;
            }
            if (absorb_void && (tmat == E_VOID || tmat == E_EVENT_HORIZON)) {
                c.record_bh_eaten(c.grid[pi]);
                c.grid[pi] = E_EMPTY; c.life[pi] = 0; c.aux[pi] = 0; c.temp[pi] = AMBIENT_TEMP;
                if (c.matter_flags) c.matter_flags[pi] = 0;
                c.updated[pi] = 1; c.mark_layer_near(py); ev.dirty = true;
                return true;
            }
            return false;
        };
        if (try_target(px + sx_s, py + sy_s, pz + sz_s)) return true;
        if (sy_s != 0 && try_target(px, py + sy_s, pz)) return true;
        if (sx_s != 0 && try_target(px + sx_s, py, pz)) return true;
        if (sz_s != 0 && try_target(px, py, pz + sz_s)) return true;
        return false;
    }

    static void detonate_at(const SimCtx &c, int cx, int cy, int cz, int radius, FastRNG &rng, TickEvents &ev) {
        int r_sq = radius * radius;
        for (int dy = -radius; dy <= radius; ++dy) {
            int py = cy + dy;
            if ((unsigned)py >= (unsigned)c.sy) continue;
            for (int dz = -radius; dz <= radius; ++dz) {
                int pz = cz + dz;
                if ((unsigned)pz >= (unsigned)c.sz) continue;
                for (int dx = -radius; dx <= radius; ++dx) {
                    int dist_sq = dx * dx + dy * dy + dz * dz;
                    if (dist_sq > r_sq) continue;
                    int px = cx + dx;
                    if ((unsigned)px >= (unsigned)c.sx) continue;
                    int pi = c.idx(px, py, pz);
                    uint8_t mat = c.grid[pi];
                    if (mat == E_CLONE || mat == E_VOID || mat == E_ANTI_VOID || mat == E_GPUMP || mat == E_MAGNET) continue;
                    if (g_lut.explosive[mat] && !(dx == 0 && dy == 0 && dz == 0)) {
                        c.grid[pi] = E_FIRE;
                        c.life[pi] = static_cast<uint8_t>(rng.range(10, 22));
                        c.aux[pi] = 0;
                        c.temp[pi] = 950.0f;
                        if (c.matter_flags) c.matter_flags[pi] = 0;
                        c.updated[pi] = 1;
                        int chain_r = (mat == E_TNT) ? 4 : (mat == CHEM_BASE + 1 ? 3 : 2);
                        queue_exp(ev, px, py, pz, chain_r);
                        continue;
                    }
                    if (dist_sq >= r_sq - 4 && rng.next_f() < 0.55f) {
                        bool is_fire = rng.next_f() < 0.65f;
                        c.grid[pi] = is_fire ? E_FIRE : E_SMOKE;
                        c.life[pi] = static_cast<uint8_t>(rng.range(12, 32));
                        c.seed[pi] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                        c.aux[pi] = 0;
                        c.temp[pi] = is_fire ? 850.0f : 260.0f;
                        if (c.matter_flags) c.matter_flags[pi] = 0;
                    } else {
                        c.grid[pi] = E_EMPTY;
                        c.life[pi] = 0;
                        c.aux[pi] = 0;
                        c.temp[pi] = AMBIENT_TEMP;
                        if (c.matter_flags) c.matter_flags[pi] = 0;
                    }
                    c.updated[pi] = 1;
                    c.mark_layer_near(py);
                }
            }
        }
        ev.dirty = true;
    }

    static bool has_powered_neighbor(const SimCtx &c, int x, int y, int z) {
        for (int k = 0; k < 6; ++k) {
            int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
            if (!c.in_bounds(nx, ny, nz)) continue;
            int ni = c.idx(nx, ny, nz);
            uint8_t nmat = c.grid[ni];
            if (nmat == E_BATTERY || nmat == E_SPARK) return true;
            if (nmat == E_METAL && c.aux[ni] >= 3) return true;
            if (nmat == E_SWITCH && c.aux[ni] >= 3) return true;
            if (nmat == E_DELAY && c.aux[ni] == 2) return true;
            if (nmat == E_NOT_GATE && c.aux[ni] == 0) return true;
            if (is_chem(nmat) && is_conductive_z(chem_z(nmat)) && c.aux[ni] >= 3) return true;
            if (is_custom(nmat) && (g_lut.custom_flags[custom_slot(nmat)] & 16) != 0 && c.aux[ni] >= 3) return true;
        }
        return false;
    }

    static void fire_cannon(const SimCtx &c, int x, int y, int z, int dir_val, FastRNG &rng, TickEvents &ev) {
        int d = dir_val % 6;
        int ox = DIR6[d][0], oy = DIR6[d][1], oz = DIR6[d][2];
        int nx = x + ox, ny = y + oy, nz = z + oz;
        if (!c.in_bounds(nx, ny, nz) || c.grid[c.idx(nx, ny, nz)] != E_EMPTY) return;

        // Munición cargada detrás del cañón (-off)
        int bx = x - ox, by = y - oy, bz = z - oz;
        uint8_t ammo = E_EMPTY;
        if (c.in_bounds(bx, by, bz)) {
            int bi = c.idx(bx, by, bz);
            uint8_t bmat = c.grid[bi];
            if (bmat == E_TNT || bmat == E_FIREWORK || is_mobile_cell(c, bmat, bi)) {
                ammo = bmat;
            }
        }
        if (ammo != E_EMPTY) {
            int fx = nx, fy = ny, fz = nz;
            for (int dist = 1; dist <= 5; ++dist) {
                int px = x + ox * dist, py = y + oy * dist, pz = z + oz * dist;
                if (c.in_bounds(px, py, pz) && c.grid[c.idx(px, py, pz)] == E_EMPTY) {
                    fx = px; fy = py; fz = pz;
                    if (dist <= 2) {
                        c.set_voxel(px, py, pz, E_SMOKE, -1, rng, ev);
                        c.life[c.idx(px, py, pz)] = 8;
                    }
                } else break;
            }
            int ammo_aux = (ammo == E_NEUTRON || ammo == E_PHOTON) ? d : -1;
            c.set_voxel(fx, fy, fz, ammo, ammo_aux, rng, ev);
            c.updated[c.idx(fx, fy, fz)] = 1;
        } else if (d == 2) {
            c.set_voxel(nx, ny, nz, E_FIREWORK, -1, rng, ev);
        } else {
            for (int dist = 1; dist <= 5; ++dist) {
                int px = x + ox * dist, py = y + oy * dist, pz = z + oz * dist;
                if (c.in_bounds(px, py, pz) && c.grid[c.idx(px, py, pz)] == E_EMPTY) {
                    uint8_t proj = (dist == 4) ? static_cast<uint8_t>(E_LAVA) : (dist == 5 ? static_cast<uint8_t>(E_SPARK) : static_cast<uint8_t>(E_FIRE));
                    c.set_voxel(px, py, pz, proj, -1, rng, ev);
                    c.updated[c.idx(px, py, pz)] = 1;
                } else break;
            }
        }
        ev.sfx_mask |= 2;
    }

    static void energize_neighbors(const SimCtx &c, int x, int y, int z, bool from_metal, FastRNG &rng, TickEvents &ev) {
        for (int k = 0; k < 6; ++k) {
            int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
            if (!c.in_bounds(nx, ny, nz)) continue;
            int ni = c.idx(nx, ny, nz);
            uint8_t nmat = c.grid[ni];
            switch (nmat) {
                case E_METAL:
                    if (c.aux[ni] == 0) {
                        c.aux[ni] = 5;
                        if (c.temp[ni] < 90.0f) c.temp[ni] = 90.0f;
                        c.updated[ni] = 1;
                        ev.dirty = true;
                    }
                    break;
                case E_SWITCH:
                    if (c.aux[ni] == 1) { c.aux[ni] = 5; c.updated[ni] = 1; ev.dirty = true; }
                    break;
                case E_LED:
                    c.aux[ni] = 6; c.updated[ni] = 1; ev.dirty = true;
                    if (c.night_mode) ev.m_night_leds += 1;
                    break;
                case E_NOTE_BLOCK:
                    if (c.aux[ni] < 8) {
                        int note_i = c.aux[ni] & 7;
                        c.aux[ni] = static_cast<uint8_t>((5 << 3) | note_i);
                        c.updated[ni] = 1;
                        ev.dirty = true;
                        ev.notes_mask |= (1 << note_i);
                    }
                    break;
                case E_DELAY:
                    if (c.aux[ni] == 0) { c.aux[ni] = 10; c.updated[ni] = 1; ev.dirty = true; }
                    break;
                case E_CANNON:
                    if (c.life[ni] == 0) {
                        c.life[ni] = 16;
                        fire_cannon(c, nx, ny, nz, c.aux[ni], rng, ev);
                    }
                    break;
                case E_TNT:
                case E_GUNPOWDER:
                    if (from_metal && c.reactions_enabled) {
                        c.grid[ni] = E_FIRE; c.life[ni] = 12; c.temp[ni] = 950.0f;
                        queue_exp(ev, nx, ny, nz, nmat == E_TNT ? 4 : 2);
                        ev.m_electric_boom += 1;
                        c.updated[ni] = 1;
                    }
                    break;
                default:
                    if (is_custom(nmat)) {
                        uint8_t cf = g_lut.custom_flags[custom_slot(nmat)];
                        if ((cf & 16) != 0 && c.aux[ni] == 0) {
                            c.aux[ni] = 5; c.updated[ni] = 1; ev.dirty = true;
                        } else if (from_metal && c.reactions_enabled && (cf & 2) != 0) {
                            c.grid[ni] = E_FIRE; c.life[ni] = 16;
                            queue_exp(ev, nx, ny, nz, 3); c.updated[ni] = 1;
                        }
                    } else if (is_chem(nmat)) {
                        int cz = chem_z(nmat);
                        if (is_conductive_z(cz) && c.aux[ni] == 0) {
                            c.aux[ni] = 5; c.updated[ni] = 1; ev.dirty = true;
                        } else if (CHEM_TABLE[cz - 1].fam == FAM_NOBLE) {
                            c.aux[ni] = 6; c.updated[ni] = 1; ev.dirty = true;
                        } else if (from_metal && c.reactions_enabled && cz == 1) {
                            c.grid[ni] = E_FIRE; c.life[ni] = 16;
                            queue_exp(ev, nx, ny, nz, 3);
                            c.updated[ni] = 1;
                        }
                    } else if (from_metal && c.reactions_enabled && g_lut.flammable[nmat] && rng.next_f() < 0.35f) {
                        c.grid[ni] = E_FIRE;
                        c.life[ni] = static_cast<uint8_t>(rng.range(16, 32));
                        c.temp[ni] = 850.0f;
                        c.updated[ni] = 1;
                        ev.dirty = true;
                    }
                    break;
            }
        }
    }

    static void step_powder(const SimCtx &c, int x, int y, int z, int i, FastRNG &rng, TickEvents &ev) {
        if (c.gravity_dir == 0) return;
        int ny = y + c.gravity_dir;
        if ((unsigned)ny >= (unsigned)c.sy) return;
        int below_i = c.idx(x, ny, z);
        uint8_t below_mat = c.grid[below_i];
        if (below_mat == E_EMPTY) { c.move_cell(i, below_i, ny, ev); return; }
        if (is_powder_sinkable(below_mat)) {
            c.swap_cells(i, below_i, ev); c.mark_layer_near(ny); return;
        }
        int start = int(rng.next_u32() & 7);
        for (int k = 0; k < 8; ++k) {
            int d = (start + k) & 7;
            int nx = x + DDIRS[d][0], nz = z + DDIRS[d][1];
            if (c.in_bounds(nx, ny, nz)) {
                int ni = c.idx(nx, ny, nz);
                uint8_t nmat = c.grid[ni];
                if (nmat == E_EMPTY) { c.move_cell(i, ni, ny, ev); return; }
                if (nmat == E_WATER || nmat == E_OIL || nmat == E_ACID || nmat == E_NITROGEN || nmat == E_CURE) {
                    c.swap_cells(i, ni, ev); c.mark_layer_near(ny); return;
                }
            }
        }
    }

    static void step_snow(const SimCtx &c, int x, int y, int z, int i, FastRNG &rng, TickEvents &ev) {
        if (rng.next_f() < 0.45f) return;
        if (c.gravity_dir == 0) return;
        int ny = y + c.gravity_dir;
        if ((unsigned)ny >= (unsigned)c.sy) return;
        int below_i = c.idx(x, ny, z);
        uint8_t below_mat = c.grid[below_i];
        if (below_mat == E_EMPTY) { c.move_cell(i, below_i, ny, ev); return; }
        if (below_mat == E_WATER) {
            if (c.reactions_enabled && c.temp[below_i] > 8.0f && rng.next_f() < 0.08f) {
                c.grid[i] = E_WATER; c.temp[i] = 4.0f;
                c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                ev.dirty = true;
            }
            return;
        }
        if (below_mat == E_OIL || below_mat == E_SMOKE || below_mat == E_FIRE || below_mat == E_LAVA) {
            c.swap_cells(i, below_i, ev); c.mark_layer_near(ny); return;
        }
        int start = int(rng.next_u32() & 7);
        for (int k = 0; k < 8; ++k) {
            int d = (start + k) & 7;
            int nx = x + DDIRS[d][0], nz = z + DDIRS[d][1];
            if (c.in_bounds(nx, ny, nz) && c.grid[c.idx(nx, ny, nz)] == E_EMPTY) {
                c.move_cell(i, c.idx(nx, ny, nz), ny, ev); return;
            }
        }
    }

    static void step_oil(const SimCtx &c, int x, int y, int z, int i, FastRNG &rng, TickEvents &ev) {
        if (c.gravity_dir != 0) {
            int above_y = y - c.gravity_dir;
            if (c.grid[i] == E_OIL && (unsigned)above_y < (unsigned)c.sy) {
                int above_i = c.idx(x, above_y, z);
                uint8_t amat = c.grid[above_i];
                if (amat == E_WATER || amat == E_ACID) {
                    c.swap_cells(i, above_i, ev); c.mark_layer_near(above_y); return;
                }
            }
            int ny = y + c.gravity_dir;
            if ((unsigned)ny < (unsigned)c.sy) {
                int below_i = c.idx(x, ny, z);
                if (c.grid[below_i] == E_EMPTY) { c.move_cell(i, below_i, ny, ev); return; }
                int d_start = int(rng.next_u32() & 3);
                for (int k = 0; k < 4; ++k) {
                    int d = (d_start + k) & 3;
                    int nx = x + HDIRS[d][0], nz = z + HDIRS[d][1];
                    if (c.in_bounds(nx, ny, nz) && c.grid[c.idx(nx, ny, nz)] == E_EMPTY) {
                        c.move_cell(i, c.idx(nx, ny, nz), ny, ev); return;
                    }
                }
            }
        }
        int h_start = int(rng.next_u32() & 3);
        for (int k = 0; k < 4; ++k) {
            int d = (h_start + k) & 3;
            int nx = x + HDIRS[d][0], nz = z + HDIRS[d][1];
            if (c.in_bounds(nx, y, nz) && c.grid[c.idx(nx, y, nz)] == E_EMPTY) {
                c.move_cell(i, c.idx(nx, y, nz), y, ev); return;
            }
        }
    }

    static void step_water(const SimCtx &c, int x, int y, int z, int i, FastRNG &rng, TickEvents &ev) {
        if (c.gravity_dir != 0) {
            int ny = y + c.gravity_dir;
            if ((unsigned)ny < (unsigned)c.sy) {
                int below_i = c.idx(x, ny, z);
                uint8_t below_mat = c.grid[below_i];
                if (below_mat == E_EMPTY) { c.move_cell(i, below_i, ny, ev); return; }
                if (below_mat == E_OIL) { c.swap_cells(i, below_i, ev); c.mark_layer_near(ny); return; }
                int d_start = int(rng.next_u32() & 3);
                for (int k = 0; k < 4; ++k) {
                    int d = (d_start + k) & 3;
                    int nx = x + HDIRS[d][0], nz = z + HDIRS[d][1];
                    if (c.in_bounds(nx, ny, nz) && c.grid[c.idx(nx, ny, nz)] == E_EMPTY) {
                        c.move_cell(i, c.idx(nx, ny, nz), ny, ev); return;
                    }
                }
            }
        }
        int h_start = int(rng.next_u32() & 3);
        for (int k = 0; k < 4; ++k) {
            int d = (h_start + k) & 3;
            int nx = x + HDIRS[d][0], nz = z + HDIRS[d][1];
            if (c.in_bounds(nx, y, nz) && c.grid[c.idx(nx, y, nz)] == E_EMPTY) {
                c.move_cell(i, c.idx(nx, y, nz), y, ev); return;
            }
        }
    }

    static void step_lava(const SimCtx &c, int x, int y, int z, int i, FastRNG &rng, TickEvents &ev) {
        if (rng.next_f() < 0.12f) { c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF); ev.dirty = true; }
        if (c.reactions_enabled) {
            for (int k = 0; k < 6; ++k) {
                int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                if (!c.in_bounds(nx, ny, nz)) continue;
                int ni = c.idx(nx, ny, nz);
                uint8_t nmat = c.grid[ni];
                if (nmat == E_WATER) {
                    c.grid[i] = E_STONE; c.temp[i] = 350.0f; c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                    c.grid[ni] = E_SMOKE; c.life[ni] = static_cast<uint8_t>(rng.range(24, 48)); c.temp[ni] = 160.0f;
                    c.updated[i] = 1; c.updated[ni] = 1; ev.dirty = true; ev.sfx_mask |= 4;
                    return;
                } else if (nmat == E_ICE || nmat == E_SNOW) {
                    c.grid[ni] = E_WATER; c.temp[ni] = 45.0f; c.seed[ni] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                    c.updated[ni] = 1; ev.dirty = true;
                } else if (g_lut.explosive[nmat]) {
                    c.grid[ni] = E_FIRE; c.life[ni] = 12; c.temp[ni] = 950.0f;
                    queue_exp(ev, nx, ny, nz, nmat == E_TNT ? 4 : 2); c.updated[ni] = 1;
                } else if (g_lut.flammable[nmat] && rng.next_f() < (nmat == E_OIL ? 0.45f : 0.18f)) {
                    c.grid[ni] = E_FIRE; c.life[ni] = static_cast<uint8_t>(rng.range(16, 36)); c.temp[ni] = 850.0f;
                    c.seed[ni] = static_cast<uint8_t>(rng.next_u32() & 0xFF); c.updated[ni] = 1; ev.dirty = true;
                }
            }
        }
        if (c.gravity_dir != 0) {
            int ny = y + c.gravity_dir;
            if ((unsigned)ny < (unsigned)c.sy) {
                if (c.grid[c.idx(x, ny, z)] == E_EMPTY) { c.move_cell(i, c.idx(x, ny, z), ny, ev); return; }
                if (rng.next_f() < 0.45f) {
                    int d_start = int(rng.next_u32() & 3);
                    for (int k = 0; k < 4; ++k) {
                        int d = (d_start + k) & 3;
                        int nx = x + HDIRS[d][0], nz = z + HDIRS[d][1];
                        if (c.in_bounds(nx, ny, nz) && c.grid[c.idx(nx, ny, nz)] == E_EMPTY) {
                            c.move_cell(i, c.idx(nx, ny, nz), ny, ev); return;
                        }
                    }
                }
            }
        }
        if (rng.next_f() < 0.25f) {
            int h_start = int(rng.next_u32() & 3);
            for (int k = 0; k < 4; ++k) {
                int d = (h_start + k) & 3;
                int nx = x + HDIRS[d][0], nz = z + HDIRS[d][1];
                if (c.in_bounds(nx, y, nz) && c.grid[c.idx(nx, y, nz)] == E_EMPTY) {
                    c.move_cell(i, c.idx(nx, y, nz), y, ev); return;
                }
            }
        }
    }

    static void step_chem(const SimCtx &c, int x, int y, int z, int i, uint8_t mat, FastRNG &rng, TickEvents &ev) {
        int z_num = chem_z(mat);
        uint8_t fam = CHEM_TABLE[z_num - 1].fam;
        uint8_t state = CHEM_TABLE[z_num - 1].state;
        float melt_c = CHEM_TABLE[z_num - 1].melt_c;

        if (c.aux[i] > 0) {
            if (is_conductive_z(z_num)) {
                if (c.aux[i] >= 5) energize_neighbors(c, x, y, z, true, rng, ev);
                c.aux[i] -= 1;
                ev.dirty = true;
            } else if (fam == FAM_NOBLE) {
                if (c.aux[i] >= 4) {
                    for (int k = 0; k < 6; ++k) {
                        int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                        if (c.in_bounds(nx, ny, nz)) {
                            int ni = c.idx(nx, ny, nz);
                            if (c.grid[ni] == mat && c.aux[ni] < 5) {
                                c.aux[ni] = 6; c.updated[ni] = 1; ev.dirty = true;
                            }
                        }
                    }
                }
                c.aux[i] -= 1;
                ev.dirty = true;
            }
        }

        if (c.reactions_enabled) {
            if (fam == FAM_ALKALI) {
                for (int k = 0; k < 6; ++k) {
                    int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                    if (!c.in_bounds(nx, ny, nz)) continue;
                    int ni = c.idx(nx, ny, nz);
                    if (c.grid[ni] == E_WATER) {
                        int blast_r = (z_num == 3) ? 1 : (z_num == 11 ? 2 : (z_num == 19 ? 3 : 4));
                        c.grid[i] = E_FIRE; c.life[i] = 18; c.temp[i] = 1100.0f;
                        c.grid[ni] = E_SMOKE; c.life[ni] = 24;
                        queue_exp(ev, x, y, z, blast_r);
                        ev.dirty = true;
                        return;
                    }
                }
            }
            if (is_radioactive_z(z_num)) {
                if (rng.next_f() < (z_num >= 92 ? 0.025f : 0.012f)) {
                    int rd = int(rng.next_u32() % 6);
                    int nx = x + DIR6[rd][0], ny = y + DIR6[rd][1], nz = z + DIR6[rd][2];
                    if (c.in_bounds(nx, ny, nz) && c.grid[c.idx(nx, ny, nz)] == E_EMPTY) {
                        c.set_voxel(nx, ny, nz, E_NEUTRON, rd, rng, ev);
                        c.updated[c.idx(nx, ny, nz)] = 1;
                    }
                }
                if (rng.next_f() < (z_num >= 92 ? 0.0025f : 0.0018f)) {
                    int daughter_z = (z_num == 92 && rng.next_f() < 0.5f) ? 56 : 82;
                    float cur_t = c.temp[i];
                    c.set_voxel(x, y, z, static_cast<uint8_t>(CHEM_BASE + daughter_z), -1, rng, ev);
                    c.temp[i] = std::min(cur_t + 180.0f, 2600.0f);
                    ev.dirty = true;
                    return;
                }
                if ((z_num == 92 || z_num == 94) && c.temp[i] >= 1550.0f) {
                    c.grid[i] = E_FIRE; c.life[i] = 18;
                    queue_exp(ev, x, y, z, 5);
                    ev.dirty = true;
                    return;
                }
            }
            if (fam == FAM_HALOGEN && z_num <= 35 && rng.next_f() < 0.16f) {
                int k = int(rng.next_u32() % 6);
                int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                if (c.in_bounds(nx, ny, nz)) {
                    int ni = c.idx(nx, ny, nz);
                    uint8_t nmat = c.grid[ni];
                    if (nmat != E_EMPTY && !g_lut.acid_proof[nmat]) {
                        c.grid[ni] = E_SMOKE; c.life[ni] = 20; c.updated[ni] = 1;
                        if (rng.next_f() < 0.5f) c.grid[i] = E_EMPTY;
                        ev.dirty = true; ev.sfx_mask |= 4;
                        return;
                    }
                }
            }
            if (z_num == 15 && c.temp[i] >= 44.0f) {
                c.set_voxel(x, y, z, E_FIRE, -1, rng, ev);
                return;
            }
            if (z_num == 8) {
                bool has_fire = (c.temp[i] >= 350.0f);
                int h_idx = -1;
                for (int k = 0; k < 6; ++k) {
                    int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                    if (!c.in_bounds(nx, ny, nz)) continue;
                    int ni = c.idx(nx, ny, nz);
                    uint8_t nm = c.grid[ni];
                    if (nm == E_FIRE || nm == E_SPARK || nm == E_LAVA) has_fire = true;
                    else if (nm == CHEM_BASE + 1) h_idx = ni;
                }
                if (has_fire) {
                    if (h_idx >= 0) {
                        c.grid[i] = E_WATER; c.temp[i] = 85.0f; c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                        c.grid[h_idx] = E_WATER; c.temp[h_idx] = 85.0f; c.seed[h_idx] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                        c.updated[i] = 1; c.updated[h_idx] = 1; ev.dirty = true;
                        ev.codex_mask |= 64;
                        queue_exp(ev, x, y, z, 2);
                        return;
                    }
                    c.set_voxel(x, y, z, E_FIRE, -1, rng, ev);
                    c.temp[i] = 1150.0f;
                    return;
                }
            }
        }

        if (state == STATE_GAS) {
            bool light_gas = (z_num == 1 || z_num == 2 || z_num == 7 || z_num == 10);
            int dy = 0;
            if (c.gravity_dir == 0) dy = rng.range(-1, 1);
            else {
                dy = light_gas ? (rng.next_f() < 0.65f ? 1 : 0) : rng.range(-1, 1);
                if (c.gravity_dir > 0) dy = -dy;
            }
            int dx = rng.range(-1, 1), dz = rng.range(-1, 1);
            int nx = x + dx, ny = y + dy, nz = z + dz;
            if (c.in_bounds(nx, ny, nz) && c.grid[c.idx(nx, ny, nz)] == E_EMPTY) {
                c.move_cell(i, c.idx(nx, ny, nz), ny, ev);
            }
            return;
        }

        bool is_molten = (state != STATE_LIQUID && c.reactions_enabled && c.temp[i] >= melt_c);
        if (state == STATE_LIQUID || is_molten) {
            if (is_molten && c.temp[i] > 300.0f) {
                for (int k = 0; k < 6; ++k) {
                    int wx = x + DIR6[k][0], wy = y + DIR6[k][1], wz = z + DIR6[k][2];
                    if (!c.in_bounds(wx, wy, wz)) continue;
                    int wi = c.idx(wx, wy, wz);
                    if (c.grid[wi] == E_WATER) {
                        c.temp[i] = std::max(AMBIENT_TEMP, c.temp[i] - 350.0f);
                        c.grid[wi] = E_SMOKE; c.life[wi] = static_cast<uint8_t>(rng.range(20, 40)); c.temp[wi] = 140.0f;
                        c.updated[wi] = 1; ev.dirty = true; ev.sfx_mask |= 4;
                        break;
                    }
                }
            }
            if ((z_num == 80 || is_molten || z_num == 35) && c.gravity_dir != 0) {
                int ny = y + c.gravity_dir;
                if ((unsigned)ny < (unsigned)c.sy) {
                    int bi = c.idx(x, ny, z);
                    uint8_t bmat = c.grid[bi];
                    if (bmat == E_WATER || bmat == E_OIL || bmat == E_ACID || bmat == E_NITROGEN || bmat == E_CURE ||
                        (z_num == 80 && bmat == E_LAVA)) {
                        c.swap_cells(i, bi, ev); c.mark_layer_near(ny); return;
                    }
                }
            }
            step_oil(c, x, y, z, i, rng, ev);
            return;
        }

        if (z_num == 16 || z_num == 15) {
            step_powder(c, x, y, z, i, rng, ev);
        }
    }

    static void step_custom(const SimCtx &c, int x, int y, int z, int i, uint8_t mat, FastRNG &rng, TickEvents &ev) {
        int s = custom_slot(mat);
        uint8_t st = g_lut.custom_state[s];
        uint8_t cf = g_lut.custom_flags[s];
        float melt_c = g_lut.custom_melt[s];

        if (c.aux[i] > 0 && (cf & 16) != 0) {
            if (c.aux[i] >= 5) energize_neighbors(c, x, y, z, true, rng, ev);
            c.aux[i] -= 1; ev.dirty = true;
        }
        if (c.reactions_enabled) {
            if ((cf & 8) != 0 && rng.next_f() < 0.022f) {
                int rd = int(rng.next_u32() % 6);
                int nx = x + DIR6[rd][0], ny = y + DIR6[rd][1], nz = z + DIR6[rd][2];
                if (c.in_bounds(nx, ny, nz) && c.grid[c.idx(nx, ny, nz)] == E_EMPTY) {
                    c.set_voxel(nx, ny, nz, E_NEUTRON, rd, rng, ev);
                    c.updated[c.idx(nx, ny, nz)] = 1;
                }
            }
            if ((cf & 128) != 0 && rng.next_f() < 0.22f) {
                int k = int(rng.next_u32() % 6);
                int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                if (c.in_bounds(nx, ny, nz)) {
                    int ni = c.idx(nx, ny, nz);
                    uint8_t nm = c.grid[ni];
                    if (nm != E_EMPTY && nm != mat && !g_lut.acid_proof[nm]) {
                        bool mk_s = rng.next_f() < 0.45f;
                        c.grid[ni] = mk_s ? E_SMOKE : E_EMPTY;
                        c.life[ni] = mk_s ? static_cast<uint8_t>(rng.range(14, 30)) : 0;
                        c.updated[ni] = 1;
                        if (rng.next_f() < 0.45f) { c.grid[i] = E_EMPTY; c.life[i] = 0; }
                        ev.dirty = true; ev.sfx_mask |= 4;
                        return;
                    }
                }
            }
        }
        if (st == 3) {
            int dx = rng.range(-1, 1), dy = rng.range(-1, 1), dz = rng.range(-1, 1);
            int nx = x + dx, ny = y + dy, nz = z + dz;
            if (c.in_bounds(nx, ny, nz) && c.grid[c.idx(nx, ny, nz)] == E_EMPTY) {
                c.move_cell(i, c.idx(nx, ny, nz), ny, ev);
            }
            return;
        }
        if (st == 2 || (c.reactions_enabled && c.temp[i] >= melt_c)) {
            step_oil(c, x, y, z, i, rng, ev);
            return;
        }
        if (st == 1) {
            step_powder(c, x, y, z, i, rng, ev);
        }
    }

    static bool step_phase_change(const SimCtx &c, int x, int y, int z, int i, uint8_t mat, FastRNG &rng, TickEvents &ev) {
        float t = c.temp[i];
        switch (mat) {
            case E_WATER:
                if (t <= 0.0f) {
                    c.grid[i] = E_ICE; c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                    ev.dirty = true; ev.m_cryo += 1; return true;
                }
                if (t >= 100.0f) {
                    c.grid[i] = E_SMOKE; c.life[i] = static_cast<uint8_t>(rng.range(24, 48));
                    ev.dirty = true; ev.sfx_mask |= 4; return true;
                }
                break;
            case E_ICE:
            case E_SNOW:
                if (t >= 2.0f) {
                    c.grid[i] = E_WATER; c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                    ev.dirty = true; return true;
                }
                break;
            case E_SAND:
                if (t >= 1500.0f) {
                    c.grid[i] = E_GLASS; c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                    ev.dirty = true; ev.m_glass += 1; return true;
                }
                break;
            case E_SMOKE:
                if (t >= 2000.0f) {
                    c.set_voxel(x, y, z, E_PLASMA, -1, rng, ev);
                    ev.m_tokamak += 1; return true;
                }
                break;
            case E_STONE:
                if (t >= 1100.0f) {
                    c.grid[i] = E_LAVA; c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                    ev.dirty = true; return true;
                }
                break;
            case E_LAVA:
                if (t <= 480.0f) {
                    c.grid[i] = E_STONE; c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                    ev.dirty = true; return true;
                }
                break;
            case E_WOOD:
            case E_PLANT:
                if (t >= 280.0f) {
                    c.grid[i] = E_FIRE; c.life[i] = static_cast<uint8_t>(rng.range(18, 38));
                    c.temp[i] = std::max(t, 780.0f); ev.dirty = true; return true;
                }
                break;
            case E_VIRUS:
                if (t >= 240.0f) {
                    c.grid[i] = E_FIRE; c.life[i] = static_cast<uint8_t>(rng.range(16, 32));
                    c.temp[i] = std::max(t, 760.0f); ev.dirty = true; return true;
                }
                if (t <= -50.0f) {
                    c.grid[i] = E_EMPTY; c.life[i] = 0; ev.dirty = true; return true;
                }
                break;
            case E_OIL:
                if (t >= 180.0f) {
                    c.grid[i] = E_FIRE; c.life[i] = static_cast<uint8_t>(rng.range(18, 36));
                    c.temp[i] = std::max(t, 820.0f); ev.dirty = true; return true;
                }
                break;
            case E_TNT:
            case E_GUNPOWDER:
                if (t >= 280.0f) {
                    c.grid[i] = E_FIRE; c.life[i] = 12;
                    queue_exp(ev, x, y, z, mat == E_TNT ? 4 : 2);
                    ev.dirty = true; return true;
                }
                break;
            case E_IRON_DUST:
                if (t >= 1450.0f) {
                    c.grid[i] = E_LAVA; c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                    ev.dirty = true; return true;
                }
                break;
            case E_METAL:
                if (t >= 1650.0f) {
                    c.grid[i] = E_LAVA; c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                    c.aux[i] = 0; ev.dirty = true; return true;
                }
                break;
            case E_PLUTONIUM:
                if (t >= 1550.0f) {
                    c.grid[i] = E_FIRE; c.life[i] = 18;
                    queue_exp(ev, x, y, z, 5);
                    ev.dirty = true; return true;
                }
                break;
            default:
                if (is_chem(mat)) {
                    int cz = chem_z(mat);
                    uint8_t cfam = CHEM_TABLE[cz - 1].fam;
                    if (CHEM_TABLE[cz - 1].state == STATE_GAS && t >= 2000.0f) {
                        c.set_voxel(x, y, z, E_PLASMA, -1, rng, ev);
                        ev.m_tokamak += 1; return true;
                    }
                    if (cz == 1 && t >= 500.0f) {
                        c.grid[i] = E_FIRE; c.life[i] = 16; c.temp[i] = 1200.0f;
                        queue_exp(ev, x, y, z, 3); ev.dirty = true; return true;
                    }
                    if (cz == 16 && t >= 260.0f) {
                        c.grid[i] = E_FIRE; c.life[i] = static_cast<uint8_t>(rng.range(18, 36));
                        c.temp[i] = std::max(t, 780.0f); ev.dirty = true; return true;
                    }
                    if (cfam == FAM_ALKALI && t >= 320.0f) {
                        c.grid[i] = E_FIRE; c.life[i] = 18; c.temp[i] = 1050.0f;
                        if (cz >= 19) queue_exp(ev, x, y, z, cz == 19 ? 2 : 3);
                        ev.dirty = true; return true;
                    }
                    if (cfam == FAM_ALKALINE && (cz == 12 || cz == 20 || cz == 38 || cz == 56) && t >= 520.0f) {
                        c.grid[i] = (rng.next_f() < 0.45f) ? E_SPARK : E_FIRE;
                        c.life[i] = static_cast<uint8_t>(rng.range(16, 30));
                        c.aux[i] = 0; c.temp[i] = std::max(t, 1200.0f);
                        ev.dirty = true; return true;
                    }
                } else if (is_custom(mat)) {
                    uint8_t cf = g_lut.custom_flags[custom_slot(mat)];
                    if ((cf & 2) != 0 && t >= 300.0f) {
                        c.grid[i] = E_FIRE; c.life[i] = 16; c.temp[i] = 1100.0f;
                        queue_exp(ev, x, y, z, 3); ev.dirty = true; return true;
                    }
                    if ((cf & 4) != 0 && t >= 280.0f) {
                        c.grid[i] = E_FIRE; c.life[i] = static_cast<uint8_t>(rng.range(18, 36));
                        c.temp[i] = std::max(t, 820.0f); ev.dirty = true; return true;
                    }
                }
                break;
        }
        return false;
    }

    static bool step_antimatter_annihilate(const SimCtx &c, int x, int y, int z, int i, uint8_t mat, FastRNG &rng, TickEvents &ev) {
        for (int k = 0; k < 6; ++k) {
            int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
            if (!c.in_bounds(nx, ny, nz)) continue;
            int ni = c.idx(nx, ny, nz);
            uint8_t nm = c.grid[ni];
            if (nm == E_EMPTY || (c.matter_flags && c.matter_flags[ni] != 0) || is_blackhole_part(nm) || is_special_block(nm)) continue;
            int mass_z = is_chem(mat) ? chem_z(mat) : (is_custom(mat) ? chem_z(mat) : 20);
            int blast_r = std::min(6, std::max(2, 2 + mass_z / 28));
            c.grid[i] = E_PHOTON; c.aux[i] = static_cast<uint8_t>(rng.next_u32() % 6); c.life[i] = 48; c.temp[i] = 2600.0f;
            if (c.matter_flags) c.matter_flags[i] = 0;
            c.grid[ni] = E_PLASMA; c.aux[ni] = 0; c.life[ni] = 45; c.temp[ni] = 2800.0f;
            if (c.matter_flags) c.matter_flags[ni] = 0;
            c.updated[i] = 1; c.updated[ni] = 1;
            queue_exp(ev, x, y, z, blast_r);
            ev.m_antimatter += 1;
            ev.dirty = true;
            return true;
        }
        return false;
    }

    static void step_cell_pass1(const SimCtx &c, int x, int y, int z, int i, uint8_t mat,
                                FastRNG &rng, TickEvents &ev, std::vector<int> &deferred_long_range) {
        if (c.matter_flags && c.matter_flags[i] != 0 && c.reactions_enabled && !is_blackhole_part(mat)) {
            if (step_antimatter_annihilate(c, x, y, z, i, mat, rng, ev)) return;
        }
        if (is_custom(mat)) {
            step_custom(c, x, y, z, i, mat, rng, ev);
            return;
        }
        if (is_chem(mat)) {
            step_chem(c, x, y, z, i, mat, rng, ev);
            return;
        }
        switch (mat) {
            case E_SAND:
            case E_GUNPOWDER:
            case E_IRON_DUST:
                step_powder(c, x, y, z, i, rng, ev);
                break;
            case E_SNOW:
                step_snow(c, x, y, z, i, rng, ev);
                break;
            case E_PLUTONIUM:
                if (c.reactions_enabled && rng.next_f() < 0.015f) {
                    int d = int(rng.next_u32() % 6);
                    int nx = x + DIR6[d][0], ny = y + DIR6[d][1], nz = z + DIR6[d][2];
                    if (c.in_bounds(nx, ny, nz) && c.grid[c.idx(nx, ny, nz)] == E_EMPTY) {
                        c.set_voxel(nx, ny, nz, E_NEUTRON, d, rng, ev);
                        c.updated[c.idx(nx, ny, nz)] = 1;
                    }
                }
                step_powder(c, x, y, z, i, rng, ev);
                break;
            case E_WATER:
                step_water(c, x, y, z, i, rng, ev);
                break;
            case E_OIL:
                step_oil(c, x, y, z, i, rng, ev);
                break;
            case E_LAVA:
                step_lava(c, x, y, z, i, rng, ev);
                break;
            case E_ACID:
                if (c.reactions_enabled) {
                    int start_n = int(rng.next_u32() % 6);
                    for (int k = 0; k < 6; ++k) {
                        int d = (start_n + k) % 6;
                        int nx = x + DIR6[d][0], ny = y + DIR6[d][1], nz = z + DIR6[d][2];
                        if (!c.in_bounds(nx, ny, nz)) continue;
                        int ni = c.idx(nx, ny, nz);
                        uint8_t nmat = c.grid[ni];
                        if (nmat != E_EMPTY && !g_lut.acid_proof[nmat]) {
                            if (rng.next_f() < 0.30f) {
                                bool mk_smoke = rng.next_f() < 0.45f;
                                c.grid[ni] = mk_smoke ? E_SMOKE : E_EMPTY;
                                c.life[ni] = mk_smoke ? static_cast<uint8_t>(rng.range(16, 36)) : 0;
                                c.aux[ni] = 0;
                                c.temp[ni] = mk_smoke ? 75.0f : AMBIENT_TEMP;
                                c.updated[ni] = 1;
                                if (rng.next_f() < 0.65f) { c.grid[i] = E_EMPTY; c.life[i] = 0; c.temp[i] = AMBIENT_TEMP; }
                                c.updated[i] = 1; ev.dirty = true; ev.sfx_mask |= 4;
                                return;
                            }
                        }
                    }
                }
                if (c.gravity_dir != 0) {
                    int ny = y + c.gravity_dir;
                    if ((unsigned)ny < (unsigned)c.sy) {
                        int bi = c.idx(x, ny, z);
                        uint8_t bmat = c.grid[bi];
                        if (bmat == E_OIL || bmat == E_WATER) {
                            c.swap_cells(i, bi, ev); c.mark_layer_near(ny); return;
                        }
                    }
                }
                step_oil(c, x, y, z, i, rng, ev);
                break;
            case E_NITROGEN:
                if (c.reactions_enabled) {
                    if (c.life[i] <= 1) {
                        c.grid[i] = E_SMOKE; c.life[i] = static_cast<uint8_t>(rng.range(16, 32));
                        c.temp[i] = -60.0f; ev.dirty = true; return;
                    }
                    c.life[i] -= 1;
                    for (int k = 0; k < 6; ++k) {
                        int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                        if (!c.in_bounds(nx, ny, nz)) continue;
                        int ni = c.idx(nx, ny, nz);
                        uint8_t nmat = c.grid[ni];
                        if (nmat == E_WATER) {
                            c.grid[ni] = E_ICE; c.temp[ni] = -40.0f;
                            c.seed[ni] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                            c.life[i] = (c.life[i] > 6) ? static_cast<uint8_t>(c.life[i] - 5) : 1;
                            c.updated[ni] = 1; ev.dirty = true; ev.m_cryo += 1;
                        } else if (nmat == E_LAVA) {
                            c.grid[ni] = E_STONE; c.temp[ni] = 120.0f; c.seed[ni] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                            c.grid[i] = E_SMOKE; c.life[i] = static_cast<uint8_t>(rng.range(20, 40));
                            c.updated[i] = 1; c.updated[ni] = 1; ev.dirty = true; ev.sfx_mask |= 4;
                            return;
                        } else if (nmat == E_FIRE) {
                            c.grid[ni] = E_SMOKE; c.life[ni] = static_cast<uint8_t>(rng.range(14, 28));
                            c.temp[ni] = 40.0f; c.updated[ni] = 1; ev.dirty = true;
                        } else if (nmat == E_VIRUS) {
                            c.grid[ni] = E_EMPTY; c.life[ni] = 0; c.temp[ni] = -80.0f; c.updated[ni] = 1; ev.dirty = true;
                        }
                    }
                }
                step_oil(c, x, y, z, i, rng, ev);
                break;
            case E_CURE:
                if (c.reactions_enabled) {
                    bool cured_any = false;
                    for (int k = 0; k < 6; ++k) {
                        int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                        if (!c.in_bounds(nx, ny, nz)) continue;
                        int ni = c.idx(nx, ny, nz);
                        if (c.grid[ni] == E_VIRUS) {
                            cured_any = true;
                            float roll = rng.next_f();
                            uint8_t rep = (roll < 0.42f) ? static_cast<uint8_t>(E_CURE) : (roll < 0.80f ? static_cast<uint8_t>(E_PLANT) : static_cast<uint8_t>(E_EMPTY));
                            c.set_voxel(nx, ny, nz, rep, -1, rng, ev);
                            c.updated[ni] = 1;
                        }
                    }
                    if (cured_any && rng.next_f() < 0.55f) {
                        c.grid[i] = E_EMPTY; ev.dirty = true; return;
                    }
                }
                step_oil(c, x, y, z, i, rng, ev);
                break;
            case E_PLANT:
                if (c.reactions_enabled && rng.next_f() <= 0.18f) {
                    for (int k = 0; k < 6; ++k) {
                        int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                        if (!c.in_bounds(nx, ny, nz)) continue;
                        int ni = c.idx(nx, ny, nz);
                        if (c.grid[ni] == E_WATER) {
                            c.grid[ni] = E_EMPTY; c.temp[ni] = AMBIENT_TEMP; c.updated[ni] = 1;
                            if (y < c.sy - 1 && c.grid[c.idx(x, y + 1, z)] == E_EMPTY && rng.next_f() < 0.65f) {
                                c.set_voxel(x, y + 1, z, E_PLANT, -1, rng, ev);
                                c.updated[c.idx(x, y + 1, z)] = 1;
                            } else if (y < c.sy - 1 && rng.next_f() < 0.45f) {
                                int bd = int(rng.next_u32() & 3);
                                int bx = x + HDIRS[bd][0], bz = z + HDIRS[bd][1];
                                if (c.in_bounds(bx, y + 1, bz) && c.grid[c.idx(bx, y + 1, bz)] == E_EMPTY) {
                                    c.set_voxel(bx, y + 1, bz, E_PLANT, -1, rng, ev);
                                    c.updated[c.idx(bx, y + 1, bz)] = 1;
                                } else {
                                    c.set_voxel(nx, ny, nz, E_PLANT, -1, rng, ev);
                                    c.updated[ni] = 1;
                                }
                            } else {
                                c.set_voxel(nx, ny, nz, E_PLANT, -1, rng, ev);
                                c.updated[ni] = 1;
                            }
                            ev.dirty = true;
                            return;
                        }
                    }
                }
                break;
            case E_ANT: {
                if ((c.tick_counter & 1) == 1) return;
                if (c.reactions_enabled) {
                    for (int k = 0; k < 6; ++k) {
                        int hx = x + DIR6[k][0], hy = y + DIR6[k][1], hz = z + DIR6[k][2];
                        if (!c.in_bounds(hx, hy, hz)) continue;
                        uint8_t hmat = c.grid[c.idx(hx, hy, hz)];
                        if (hmat == E_LAVA || hmat == E_FIRE) {
                            c.set_voxel(x, y, z, E_FIRE, -1, rng, ev); return;
                        }
                        if (hmat == E_ACID && rng.next_f() < 0.35f) {
                            c.grid[i] = E_SMOKE; c.life[i] = 14; ev.dirty = true; return;
                        }
                    }
                }
                if (c.gravity_dir != 0) {
                    int by = y + c.gravity_dir;
                    if ((unsigned)by < (unsigned)c.sy) {
                        int bi = c.idx(x, by, z);
                        uint8_t bmat = c.grid[bi];
                        if (bmat == E_EMPTY) { c.move_cell(i, bi, by, ev); return; }
                        int uy = y - c.gravity_dir;
                        if (bmat == E_WATER && (unsigned)uy < (unsigned)c.sy) {
                            int ui = c.idx(x, uy, z);
                            if (c.grid[ui] == E_EMPTY && rng.next_f() < 0.5f) { c.move_cell(i, ui, uy, ev); return; }
                        }
                        if (c.reactions_enabled && (bmat == E_SAND || bmat == E_SNOW) && rng.next_f() < 0.12f) {
                            c.grid[bi] = E_EMPTY; c.move_cell(i, bi, by, ev); return;
                        }
                    }
                }
                int dir_idx = c.aux[i] & 3;
                if (rng.next_f() < 0.22f) { dir_idx = int(rng.next_u32() & 3); c.aux[i] = static_cast<uint8_t>(dir_idx); }
                int nx = x + HDIRS[dir_idx][0], nz = z + HDIRS[dir_idx][1];
                if (!c.in_bounds(nx, y, nz)) { c.aux[i] = static_cast<uint8_t>((dir_idx + 1 + (rng.next_u32() & 1)) & 3); return; }
                int ni = c.idx(nx, y, nz);
                uint8_t nmat = c.grid[ni];
                if (nmat == E_EMPTY) { c.move_cell(i, ni, y, ev); return; }
                if (c.reactions_enabled && (nmat == E_SAND || nmat == E_SNOW)) {
                    c.grid[ni] = E_EMPTY; c.move_cell(i, ni, y, ev); return;
                }
                if (c.reactions_enabled && nmat == E_WOOD && rng.next_f() < 0.08f) {
                    c.grid[ni] = E_EMPTY; c.move_cell(i, ni, y, ev); return;
                }
                if (c.reactions_enabled && nmat == E_PLANT) {
                    c.grid[ni] = E_EMPTY; c.move_cell(i, ni, y, ev);
                    if (rng.next_f() < 0.20f && c.voxel_count < c.total / 2) {
                        c.set_voxel(x, y, z, E_ANT, -1, rng, ev); c.updated[i] = 1;
                    }
                    return;
                }
                if (y + 1 < c.sy) {
                    int up_ni = c.idx(nx, y + 1, nz);
                    uint8_t up_mat = c.grid[up_ni];
                    if (up_mat == E_EMPTY) { c.move_cell(i, up_ni, y + 1, ev); return; }
                    if (c.reactions_enabled && (up_mat == E_SAND || up_mat == E_SNOW) && rng.next_f() < 0.25f) {
                        c.grid[up_ni] = E_EMPTY; c.move_cell(i, up_ni, y + 1, ev); return;
                    }
                }
                c.aux[i] = static_cast<uint8_t>((dir_idx + 1 + int(rng.next_u32() % 3)) & 3);
                break;
            }
            case E_VIRUS:
                if (c.reactions_enabled && rng.next_f() <= 0.16f) {
                    int k = int(rng.next_u32() % 6);
                    int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                    if (c.in_bounds(nx, ny, nz)) {
                        int ni = c.idx(nx, ny, nz);
                        uint8_t nmat = c.grid[ni];
                        if (nmat == E_WOOD || nmat == E_PLANT || nmat == E_ICE ||
                            nmat == E_ANT || nmat == E_SAND || nmat == E_SNOW) {
                            c.set_voxel(nx, ny, nz, E_VIRUS, -1, rng, ev); c.updated[ni] = 1;
                        }
                    }
                }
                break;
            case E_CLONE: {
                uint8_t stored = c.aux[i];
                if (stored == E_EMPTY) {
                    for (int k = 0; k < 6; ++k) {
                        int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                        if (!c.in_bounds(nx, ny, nz)) continue;
                        uint8_t nmat = c.grid[c.idx(nx, ny, nz)];
                        if (nmat != E_EMPTY && nmat != E_CLONE && nmat != E_VOID && nmat != E_GPUMP && nmat != E_MAGNET) {
                            c.aux[i] = nmat; ev.dirty = true; return;
                        }
                    }
                    return;
                }
                if (rng.next_f() > 0.35f) return;
                int start = int(rng.next_u32() % 6);
                for (int k = 0; k < 6; ++k) {
                    int d = (start + k) % 6;
                    int nx = x + DIR6[d][0], ny = y + DIR6[d][1], nz = z + DIR6[d][2];
                    if (c.in_bounds(nx, ny, nz) && c.grid[c.idx(nx, ny, nz)] == E_EMPTY) {
                        int spawn_aux = (stored == E_NEUTRON || stored == E_PHOTON) ? d : -1;
                        c.set_voxel(nx, ny, nz, stored, spawn_aux, rng, ev);
                        c.updated[c.idx(nx, ny, nz)] = 1;
                        return;
                    }
                }
                break;
            }
            case E_VOID:
            case E_ANTI_VOID:
            case E_GPUMP:
            case E_MAGNET:
            case E_ROTARY_MOTOR:
            case E_STAR_CORE:
            case E_PLANET_CORE:
            case E_THRUSTER:
                deferred_long_range.push_back(i);
                break;
            case E_EVENT_HORIZON:
                for (int k = 0; k < 6; ++k) {
                    int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                    if (!c.in_bounds(nx, ny, nz)) continue;
                    int ni = c.idx(nx, ny, nz);
                    uint8_t nm = c.grid[ni];
                    if (nm != E_EMPTY && !is_blackhole_part(nm) && !is_special_block(nm)) {
                        c.record_bh_eaten(nm);
                        c.grid[ni] = E_EMPTY; c.life[ni] = 0; c.aux[ni] = 0; c.temp[ni] = AMBIENT_TEMP;
                        c.updated[ni] = 1; c.mark_layer_near(ny); ev.dirty = true;
                    }
                }
                if (c.life[i] <= 1) {
                    c.grid[i] = E_EMPTY; c.life[i] = 0; c.aux[i] = 0; c.temp[i] = AMBIENT_TEMP; ev.dirty = true;
                } else {
                    c.life[i] -= 1;
                }
                break;
            case E_LIGHT_BLOCK:
                if (c.aux[i] >= 1) {
                    c.seed[i] = static_cast<uint8_t>((c.seed[i] + 19) & 0xFF);
                    ev.dirty = true;
                    if (c.life[i] <= 1) {
                        c.grid[i] = E_EMPTY; c.life[i] = 0; c.aux[i] = 0; c.temp[i] = AMBIENT_TEMP;
                    } else {
                        c.life[i] -= 1;
                    }
                }
                break;
            case E_LASER:
                if ((c.tick_counter % 3) == 0) {
                    int d = c.aux[i] % 6;
                    int nx = x + DIR6[d][0], ny = y + DIR6[d][1], nz = z + DIR6[d][2];
                    if (c.in_bounds(nx, ny, nz) && c.grid[c.idx(nx, ny, nz)] == E_EMPTY) {
                        c.set_voxel(nx, ny, nz, E_PHOTON, d, rng, ev);
                        c.updated[c.idx(nx, ny, nz)] = 1;
                    }
                }
                break;
            case E_BATTERY:
                if ((c.tick_counter % 4) == 0) energize_neighbors(c, x, y, z, false, rng, ev);
                break;
            case E_NOT_GATE: {
                bool powered = has_powered_neighbor(c, x, y, z);
                uint8_t new_aux = powered ? 1 : 0;
                if (c.aux[i] != new_aux) { c.aux[i] = new_aux; ev.dirty = true; }
                if (!powered && (c.tick_counter % 10) == 0) energize_neighbors(c, x, y, z, false, rng, ev);
                break;
            }
            case E_CANNON:
                if (c.life[i] > 0) c.life[i] -= 1;
                break;
            case E_DELAY:
                if (c.aux[i] > 0) {
                    if (c.aux[i] == 2) energize_neighbors(c, x, y, z, true, rng, ev);
                    c.aux[i] -= 1; ev.dirty = true;
                }
                break;
            case E_NOTE_BLOCK:
                if (c.aux[i] >= 8) {
                    uint8_t v = c.aux[i];
                    uint8_t note = v & 7;
                    uint8_t flash = v >> 3;
                    c.aux[i] = (flash > 1) ? static_cast<uint8_t>(((flash - 1) << 3) | note) : note;
                    ev.dirty = true;
                }
                break;
            case E_SWITCH:
                if (c.aux[i] >= 2) {
                    if (c.aux[i] >= 5) energize_neighbors(c, x, y, z, false, rng, ev);
                    c.aux[i] = std::max<uint8_t>(1, c.aux[i] - 1);
                    ev.dirty = true;
                }
                break;
            case E_LED:
                if (c.aux[i] > 0) {
                    uint8_t power = c.aux[i];
                    if (power >= 5) {
                        for (int k = 0; k < 6; ++k) {
                            int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                            if (!c.in_bounds(nx, ny, nz)) continue;
                            int ni = c.idx(nx, ny, nz);
                            if (c.grid[ni] == E_LED && c.aux[ni] < power - 1) {
                                c.aux[ni] = power; c.updated[ni] = 1; ev.dirty = true;
                                if (c.night_mode) ev.m_night_leds += 1;
                            }
                        }
                    }
                    c.aux[i] = power - 1;
                    ev.dirty = true;
                }
                break;
            case E_METAL:
                if (c.aux[i] > 0) {
                    if (c.aux[i] >= 5) energize_neighbors(c, x, y, z, true, rng, ev);
                    c.aux[i] -= 1;
                    ev.dirty = true;
                }
                break;
            default:
                break;
        }
    }

    static int reflect_photon_dir(int d, int mirror_mode) {
        if (mirror_mode == 2) return d != 2 ? 2 : 0;
        if (mirror_mode == 1) {
            switch (d) {
                case 0: return 5; case 5: return 0; case 1: return 4; case 4: return 1;
                case 2: return 0; case 3: return 1;
            }
        }
        switch (d) {
            case 0: return 4; case 4: return 0; case 1: return 5; case 5: return 1;
            case 2: return 4; case 3: return 5;
        }
        return d;
    }

    static void step_cell_pass2(const SimCtx &c, int x, int y, int z, int i, uint8_t mat, FastRNG &rng, TickEvents &ev) {
        switch (mat) {
            case E_FIRE: {
                if (c.life[i] <= 1) {
                    if (rng.next_f() < 0.45f) { c.grid[i] = E_SMOKE; c.life[i] = static_cast<uint8_t>(rng.range(20, 48)); c.temp[i] = 140.0f; }
                    else { c.grid[i] = E_EMPTY; c.life[i] = 0; c.temp[i] = AMBIENT_TEMP; }
                    ev.dirty = true; return;
                }
                c.life[i] -= 1; c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF); ev.dirty = true;
                if (c.reactions_enabled) {
                    for (int k = 0; k < 6; ++k) {
                        int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                        if (!c.in_bounds(nx, ny, nz)) continue;
                        int ni = c.idx(nx, ny, nz);
                        uint8_t nmat = c.grid[ni];
                        if (nmat == E_WATER) {
                            c.grid[i] = E_SMOKE; c.life[i] = static_cast<uint8_t>(rng.range(18, 36)); c.temp[i] = 110.0f;
                            c.temp[ni] = std::min(c.temp[ni] + 35.0f, 120.0f);
                            if (rng.next_f() < 0.35f) {
                                c.grid[ni] = E_EMPTY; c.life[ni] = 0; c.temp[ni] = AMBIENT_TEMP;
                            }
                            c.updated[i] = 1; c.updated[ni] = 1; ev.sfx_mask |= 4;
                            return;
                        } else if ((nmat == E_ICE || nmat == E_SNOW) && rng.next_f() < 0.35f) {
                            c.grid[ni] = E_WATER; c.temp[ni] = 28.0f; c.seed[ni] = static_cast<uint8_t>(rng.next_u32() & 0xFF); c.updated[ni] = 1;
                        } else if (g_lut.explosive[nmat]) {
                            c.grid[ni] = E_FIRE; c.life[ni] = 12; c.temp[ni] = 950.0f;
                            int er = (nmat == E_TNT) ? 4 : (nmat == CHEM_BASE + 1 ? 3 : 2);
                            queue_exp(ev, nx, ny, nz, er); c.updated[ni] = 1;
                        } else if (g_lut.flammable[nmat] && rng.next_f() < (nmat == E_OIL ? 0.48f : 0.12f)) {
                            c.grid[ni] = E_FIRE; c.life[ni] = static_cast<uint8_t>(rng.range(18, 40)); c.temp[ni] = 850.0f;
                            c.seed[ni] = static_cast<uint8_t>(rng.next_u32() & 0xFF); c.updated[ni] = 1;
                        }
                    }
                }
                int ry = y + (c.gravity_dir == 0 ? rng.range(-1, 1) : (c.gravity_dir < 0 ? 1 : -1));
                if ((unsigned)ry < (unsigned)c.sy && rng.next_f() < 0.65f) {
                    int nx = x + rng.range(-1, 1), nz = z + rng.range(-1, 1);
                    if (c.in_bounds(nx, ry, nz) && c.grid[c.idx(nx, ry, nz)] == E_EMPTY) {
                        c.move_cell(i, c.idx(nx, ry, nz), ry, ev);
                    }
                }
                break;
            }
            case E_SMOKE: {
                if (c.life[i] <= 1) { c.grid[i] = E_EMPTY; c.life[i] = 0; c.temp[i] = AMBIENT_TEMP; ev.dirty = true; return; }
                c.life[i] -= 1;
                int ry = y + (c.gravity_dir == 0 ? rng.range(-1, 1) : (c.gravity_dir < 0 ? 1 : -1));
                if ((unsigned)ry < (unsigned)c.sy) {
                    int nx = x + rng.range(-1, 1), nz = z + rng.range(-1, 1);
                    if (c.in_bounds(nx, ry, nz) && c.grid[c.idx(nx, ry, nz)] == E_EMPTY) {
                        c.move_cell(i, c.idx(nx, ry, nz), ry, ev); return;
                    }
                    if (c.grid[c.idx(x, ry, z)] == E_EMPTY) { c.move_cell(i, c.idx(x, ry, z), ry, ev); return; }
                }
                int d = int(rng.next_u32() & 3);
                int sx = x + HDIRS[d][0], sz = z + HDIRS[d][1];
                if (c.in_bounds(sx, y, sz) && c.grid[c.idx(sx, y, sz)] == E_EMPTY) {
                    c.move_cell(i, c.idx(sx, y, sz), y, ev);
                }
                break;
            }
            case E_SPARK: {
                if (c.life[i] <= 1) { c.grid[i] = E_EMPTY; c.life[i] = 0; c.temp[i] = AMBIENT_TEMP; ev.dirty = true; return; }
                c.life[i] -= 1; c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF); ev.dirty = true;
                if (c.aux[i] == 0) {
                    energize_neighbors(c, x, y, z, true, rng, ev);
                    int dx = rng.range(-1, 1), dy = rng.range(-1, 1), dz = rng.range(-1, 1);
                    if (c.in_bounds(x + dx, y + dy, z + dz)) {
                        int ni = c.idx(x + dx, y + dy, z + dz);
                        if (c.grid[ni] == E_EMPTY) c.move_cell(i, ni, y + dy, ev);
                    }
                } else {
                    int dx = (rng.next_f() < 0.45f) ? rng.range(-1, 1) : 0;
                    int dz = (rng.next_f() < 0.45f) ? rng.range(-1, 1) : 0;
                    int dy = (c.gravity_dir != 0 && rng.next_f() < 0.65f) ? c.gravity_dir : rng.range(-1, 1);
                    if (c.in_bounds(x + dx, y + dy, z + dz)) {
                        int ni = c.idx(x + dx, y + dy, z + dz);
                        if (c.grid[ni] == E_EMPTY) c.move_cell(i, ni, y + dy, ev);
                    }
                }
                break;
            }
            case E_NEUTRON: {
                if (c.life[i] <= 1) { c.grid[i] = E_EMPTY; c.life[i] = 0; c.temp[i] = AMBIENT_TEMP; ev.dirty = true; return; }
                c.life[i] -= 1;
                int d = c.aux[i] % 6;
                int ox = DIR6[d][0], oy = DIR6[d][1], oz = DIR6[d][2];
                int nx = x + ox, ny = y + oy, nz = z + oz;
                if (!c.in_bounds(nx, ny, nz)) { c.grid[i] = E_EMPTY; c.life[i] = 0; ev.dirty = true; return; }
                int ni = c.idx(nx, ny, nz);
                uint8_t nmat = c.grid[ni];
                if (nmat == E_EMPTY) { c.move_cell(i, ni, ny, ev); return; }
                if (!c.reactions_enabled) { c.aux[i] = static_cast<uint8_t>(rng.next_u32() % 6); return; }
                if (nmat == E_GRAPHITE || nmat == CHEM_BASE + 6) {
                    c.temp[ni] = std::min(c.temp[ni] + 15.0f, 2600.0f);
                    c.grid[i] = E_EMPTY; c.life[i] = 0; ev.dirty = true; return;
                }
                if (nmat == E_PLUTONIUM || (is_chem(nmat) && is_radioactive_z(chem_z(nmat)))) {
                    bool is_u = (nmat == CHEM_BASE + 92);
                    c.temp[ni] = std::min(c.temp[ni] + 720.0f, 3000.0f);
                    if (is_u) {
                        c.set_voxel(nx, ny, nz, CHEM_BASE + 56, -1, rng, ev);
                        c.temp[ni] = 1100.0f;
                    }
                    ev.m_nuclear += 1; ev.sfx_mask |= 2;
                    int spawned = 0;
                    for (int k = 0; k < 6; ++k) {
                        int rd = (d + k + 1) % 6;
                        int px = nx + DIR6[rd][0], py = ny + DIR6[rd][1], pz = nz + DIR6[rd][2];
                        if (!c.in_bounds(px, py, pz)) continue;
                        int si = c.idx(px, py, pz);
                        uint8_t smat = c.grid[si];
                        if (smat == E_EMPTY) {
                            uint8_t prod = (spawned < 2) ? static_cast<uint8_t>(E_NEUTRON) : (is_u ? static_cast<uint8_t>(CHEM_BASE + 36) : static_cast<uint8_t>(E_FIRE));
                            c.set_voxel(px, py, pz, prod, rd, rng, ev);
                            c.updated[si] = 1;
                            if (++spawned >= 3) break;
                        } else if (smat == E_PLUTONIUM || (is_chem(smat) && is_radioactive_z(chem_z(smat)))) {
                            c.temp[si] = std::min(c.temp[si] + 180.0f, 3000.0f);
                        }
                    }
                    c.grid[i] = E_EMPTY; c.life[i] = 0; ev.dirty = true; return;
                }
                if (nmat == E_WATER) {
                    c.temp[ni] = std::min(c.temp[ni] + 45.0f, 400.0f);
                    c.aux[i] = static_cast<uint8_t>(rng.next_u32() % 6); ev.dirty = true; return;
                }
                if (nmat == E_GLASS) {
                    int gx = nx + ox, gy = ny + oy, gz = nz + oz;
                    for (int sg = 0; sg < 8; ++sg) {
                        if (!c.in_bounds(gx, gy, gz)) break;
                        uint8_t gmat = c.grid[c.idx(gx, gy, gz)];
                        if (gmat == E_EMPTY) { c.move_cell(i, c.idx(gx, gy, gz), gy, ev); return; }
                        if (gmat != E_GLASS) break;
                        gx += ox; gy += oy; gz += oz;
                    }
                }
                c.aux[i] = static_cast<uint8_t>(rng.next_u32() % 6);
                break;
            }
            case E_PHOTON: {
                if (c.life[i] <= 1) { c.grid[i] = E_EMPTY; c.life[i] = 0; ev.dirty = true; return; }
                c.life[i] -= 1;
                int cx = x, cy = y, cz = z, ci = i;
                for (int hop = 0; hop < 2; ++hop) {
                    int d = c.aux[ci] % 6;
                    int ox = DIR6[d][0], oy = DIR6[d][1], oz = DIR6[d][2];
                    int nx = cx + ox, ny = cy + oy, nz = cz + oz;
                    if (!c.in_bounds(nx, ny, nz)) { c.grid[ci] = E_EMPTY; c.life[ci] = 0; ev.dirty = true; return; }
                    int ni = c.idx(nx, ny, nz);
                    uint8_t nmat = c.grid[ni];
                    if (nmat == E_EMPTY) {
                        c.move_cell(ci, ni, ny, ev); cx = nx; cy = ny; cz = nz; ci = ni; continue;
                    }
                    if (nmat == E_GLASS) {
                        int gx = nx + ox, gy = ny + oy, gz = nz + oz;
                        bool passed = false;
                        for (int sg = 0; sg < 8; ++sg) {
                            if (!c.in_bounds(gx, gy, gz)) break;
                            uint8_t gmat = c.grid[c.idx(gx, gy, gz)];
                            if (gmat == E_EMPTY) {
                                int gi = c.idx(gx, gy, gz);
                                c.move_cell(ci, gi, gy, ev); cx = gx; cy = gy; cz = gz; ci = gi;
                                passed = true; break;
                            }
                            if (gmat != E_GLASS) break;
                            gx += ox; gy += oy; gz += oz;
                        }
                        if (passed) continue;
                    }
                    if (nmat == E_MIRROR) {
                        int new_d = reflect_photon_dir(d, c.aux[ni]);
                        c.aux[ci] = static_cast<uint8_t>(new_d);
                        int rx = cx + DIR6[new_d][0], ry = cy + DIR6[new_d][1], rz = cz + DIR6[new_d][2];
                        ev.m_laser += 1;
                        if (c.in_bounds(rx, ry, rz) && c.grid[c.idx(rx, ry, rz)] == E_EMPTY) {
                            c.move_cell(ci, c.idx(rx, ry, rz), ry, ev);
                        }
                        return;
                    }
                    if (c.reactions_enabled) {
                        c.temp[ni] = std::min(c.temp[ni] + 280.0f, 3000.0f);
                    }
                    c.mark_layer_near(ny);
                    c.grid[ci] = E_EMPTY; c.life[ci] = 0; ev.dirty = true;
                    return;
                }
                break;
            }
            case E_FIREWORK: {
                bool burst = (c.life[i] <= 1 || y >= c.sy - 2);
                if (!burst) {
                    int up_i = c.idx(x, y + 1, z);
                    if (c.grid[up_i] != E_EMPTY) burst = true;
                    else {
                        c.life[i] -= 1;
                        uint8_t hue_seed = c.seed[i];
                        c.move_cell(i, up_i, y + 1, ev);
                        c.seed[up_i] = hue_seed;
                        if (rng.next_f() < 0.65f) {
                            c.set_voxel(x, y, z, E_SMOKE, -1, rng, ev);
                            c.life[i] = static_cast<uint8_t>(rng.range(6, 14));
                            c.updated[i] = 1;
                        }
                        return;
                    }
                }
                uint8_t base_hue = c.seed[i];
                c.grid[i] = E_EMPTY; c.life[i] = 0;
                for (int dy = -3; dy <= 3; ++dy) {
                    for (int dz = -3; dz <= 3; ++dz) {
                        for (int dx = -3; dx <= 3; ++dx) {
                            int dsq = dx * dx + dy * dy + dz * dz;
                            if (dsq > 9 || dsq < 2 || rng.next_f() > 0.48f) continue;
                            int px = x + dx, py = y + dy, pz = z + dz;
                            if (c.in_bounds(px, py, pz) && c.grid[c.idx(px, py, pz)] == E_EMPTY) {
                                int sh = (int(base_hue) + rng.range(-24, 24)) & 0xFF;
                                if (sh == 0) sh = 1;
                                c.set_voxel(px, py, pz, E_SPARK, sh, rng, ev);
                                int pi = c.idx(px, py, pz);
                                c.life[pi] = static_cast<uint8_t>(rng.range(12, 24));
                                c.updated[pi] = 1;
                            }
                        }
                    }
                }
                ev.sfx_mask |= 2; ev.dirty = true;
                break;
            }
            case E_PLASMA: {
                if (c.life[i] <= 1) {
                    bool mk_f = rng.next_f() < 0.35f;
                    c.grid[i] = mk_f ? E_FIRE : E_EMPTY;
                    c.life[i] = mk_f ? 14 : 0;
                    c.temp[i] = mk_f ? 900.0f : AMBIENT_TEMP;
                    if (c.matter_flags) c.matter_flags[i] = 0;
                    ev.dirty = true; return;
                }
                c.life[i] -= 1; c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF); ev.dirty = true;
                for (int k = 0; k < 6; ++k) {
                    int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                    if (!c.in_bounds(nx, ny, nz)) continue;
                    int ni = c.idx(nx, ny, nz);
                    uint8_t nm = c.grid[ni];
                    if (nm == E_METAL || (is_chem(nm) && is_conductive_z(chem_z(nm)))) {
                        if (c.aux[ni] == 0) { c.aux[ni] = 5; c.updated[ni] = 1; ev.m_tokamak += 1; }
                    }
                }
                int dx = rng.range(-1, 1), dy = rng.range(-1, 1), dz = rng.range(-1, 1);
                if (c.in_bounds(x + dx, y + dy, z + dz)) {
                    int ni = c.idx(x + dx, y + dy, z + dz);
                    if (c.grid[ni] == E_EMPTY) c.move_cell(i, ni, y + dy, ev);
                }
                break;
            }
            default:
                break;
        }
    }

    static inline int signi_fast(int v) { return (v > 0) - (v < 0); }

    static void explode_blackhole(const SimCtx &c, int cx, int cy, int cz, int level, FastRNG &rng, TickEvents &ev) {
        int clean_r = level + 3;
        int clean_r_sq = clean_r * clean_r;
        for (int dy = -clean_r; dy <= clean_r; ++dy) {
            int py = cy + dy;
            if ((unsigned)py >= (unsigned)c.sy) continue;
            for (int dz = -clean_r; dz <= clean_r; ++dz) {
                int pz = cz + dz;
                if ((unsigned)pz >= (unsigned)c.sz) continue;
                for (int dx = -clean_r; dx <= clean_r; ++dx) {
                    if (dx*dx + dy*dy + dz*dz > clean_r_sq) continue;
                    int px = cx + dx;
                    if ((unsigned)px >= (unsigned)c.sx) continue;
                    int pi = c.idx(px, py, pz);
                    if (is_blackhole_part(c.grid[pi])) {
                        c.grid[pi] = E_EMPTY; c.life[pi] = 0; c.aux[pi] = 0; c.temp[pi] = AMBIENT_TEMP;
                        c.updated[pi] = 1; c.mark_layer_near(py);
                    }
                }
            }
        }

        std::vector<uint8_t> eject;
        eject.reserve(240);
        if (c.bh_stomach) {
            for (int m = 1; m < 256; ++m) {
                int cnt = c.bh_stomach[m];
                if (cnt <= 0) continue;
                int pairs = cnt / 2;
                int rem = cnt & 1;
                if (pairs > 0) {
                    int fz = fusion_next_z(static_cast<uint8_t>(m));
                    uint8_t fid = static_cast<uint8_t>(CHEM_BASE + fz);
                    int spawn_n = std::min(pairs, 48);
                    for (int k = 0; k < spawn_n; ++k) eject.push_back(fid);
                    if (fz >= CUSTOM_MIN_Z && fz <= CUSTOM_MAX_Z) {
                        if (std::find(ev.discovered_z.begin(), ev.discovered_z.end(), fz) == ev.discovered_z.end())
                            ev.discovered_z.push_back(fz);
                    }
                }
                if (rem > 0 && eject.size() < 240) eject.push_back(static_cast<uint8_t>(m));
                c.bh_stomach[m] = 0;
            }
        }

        int max_span = std::max(8, std::min(std::min(c.sx, c.sz) / 2, 10 + level * 3));
        int y_span = std::min(max_span, c.sy / 2);
        int placed = 0;
        for (uint8_t fid : eject) {
            if (placed >= 220) break;
            for (int t = 0; t < 6; ++t) {
                int rx = cx + rng.range(-max_span, max_span);
                int ry = cy + rng.range(-y_span, y_span);
                int rz = cz + rng.range(-max_span, max_span);
                if (!c.in_bounds(rx, ry, rz)) continue;
                int ri = c.idx(rx, ry, rz);
                uint8_t rm = c.grid[ri];
                if (rm == E_EMPTY || rm == E_SMOKE || rm == E_FIRE) {
                    c.set_voxel(rx, ry, rz, fid, -1, rng, ev);
                    c.updated[ri] = 1;
                    ++placed;
                    break;
                }
            }
        }
        int spark_n = 28 + level * 10;
        for (int s = 0; s < spark_n; ++s) {
            int sx = cx + rng.range(-4 - level, 4 + level);
            int sy = cy + rng.range(-4 - level, 4 + level);
            int sz = cz + rng.range(-4 - level, 4 + level);
            if (c.in_bounds(sx, sy, sz) && c.grid[c.idx(sx, sy, sz)] == E_EMPTY) {
                c.set_voxel(sx, sy, sz, E_SPARK, 36, rng, ev);
                int si = c.idx(sx, sy, sz);
                c.life[si] = static_cast<uint8_t>(rng.range(16, 30));
                c.updated[si] = 1;
            }
        }
        if (ev.exp_intensity < 1.4f) ev.exp_intensity = 1.4f;
        ev.sfx_mask |= 1;
        if (placed > 0) ev.codex_mask |= 1;
        if (!ev.discovered_z.empty()) ev.codex_mask |= 128;
        ev.dirty = true;
    }

    static void explode_anti_blackhole(const SimCtx &c, int cx, int cy, int cz, int level, FastRNG &rng, TickEvents &ev) {
        int clean_r = level + 3;
        int clean_r_sq = clean_r * clean_r;
        for (int dy = -clean_r; dy <= clean_r; ++dy) {
            int py = cy + dy;
            if ((unsigned)py >= (unsigned)c.sy) continue;
            for (int dz = -clean_r; dz <= clean_r; ++dz) {
                int pz = cz + dz;
                if ((unsigned)pz >= (unsigned)c.sz) continue;
                for (int dx = -clean_r; dx <= clean_r; ++dx) {
                    if (dx*dx + dy*dy + dz*dz > clean_r_sq) continue;
                    int px = cx + dx;
                    if ((unsigned)px >= (unsigned)c.sx) continue;
                    int pi = c.idx(px, py, pz);
                    if (is_blackhole_part(c.grid[pi])) {
                        c.grid[pi] = E_EMPTY; c.life[pi] = 0; c.aux[pi] = 0; c.temp[pi] = AMBIENT_TEMP;
                        if (c.matter_flags) c.matter_flags[pi] = 0;
                        c.updated[pi] = 1; c.mark_layer_near(py);
                    }
                }
            }
        }
        std::vector<uint8_t> eject;
        eject.reserve(200);
        if (c.bh_stomach) {
            for (int m = 1; m < 256; ++m) {
                int cnt = c.bh_stomach[m];
                if (cnt <= 0) continue;
                int sn = std::min(cnt, 40);
                for (int k = 0; k < sn; ++k) eject.push_back(static_cast<uint8_t>(m));
                c.bh_stomach[m] = 0;
            }
        }
        int max_span = std::max(8, std::min(std::min(c.sx, c.sz) / 2, 10 + level * 3));
        int y_span = std::min(max_span, c.sy / 2);
        int placed = 0;
        for (uint8_t fid : eject) {
            if (placed >= 200) break;
            for (int t = 0; t < 6; ++t) {
                int rx = cx + rng.range(-max_span, max_span);
                int ry = cy + rng.range(-y_span, y_span);
                int rz = cz + rng.range(-max_span, max_span);
                if (!c.in_bounds(rx, ry, rz)) continue;
                int ri = c.idx(rx, ry, rz);
                if (c.grid[ri] == E_EMPTY) {
                    c.set_voxel(rx, ry, rz, fid, -1, rng, ev, true);
                    c.updated[ri] = 1; ++placed; break;
                }
            }
        }
        for (int s = 0; s < 28 + level * 8; ++s) {
            int sx = cx + rng.range(-4 - level, 4 + level);
            int sy = cy + rng.range(-4 - level, 4 + level);
            int sz = cz + rng.range(-4 - level, 4 + level);
            if (c.in_bounds(sx, sy, sz) && c.grid[c.idx(sx, sy, sz)] == E_EMPTY) {
                c.set_voxel(sx, sy, sz, E_SPARK, 165, rng, ev);
                int si = c.idx(sx, sy, sz);
                c.life[si] = static_cast<uint8_t>(rng.range(16, 28)); c.updated[si] = 1;
            }
        }
        if (ev.exp_intensity < 1.3f) ev.exp_intensity = 1.3f;
        ev.sfx_mask |= 1;
        if (placed > 0) ev.codex_mask |= 2;
        ev.dirty = true;
    }

    static void step_long_range(const SimCtx &c, int i, FastRNG &rng, TickEvents &ev) {
        int y = i / c.stride_y;
        int rem = i - y * c.stride_y;
        int z = rem / c.sx;
        int x = rem - z * c.sx;
        uint8_t mat = c.grid[i];
        if (mat == E_VOID) {
            int level = c.aux[i] < 1 ? 1 : (c.aux[i] > 5 ? 5 : int(c.aux[i]));
            c.aux[i] = static_cast<uint8_t>(level);
            if (c.life[i] == 0) c.life[i] = 180;

            int horizon_r = (level == 1) ? 1 : (level <= 3 ? 2 : 3);
            int horizon_r_sq = horizon_r * horizon_r;
            int ring_in = horizon_r + 1;
            int ring_out = horizon_r + (level < 5 ? 2 : 3);
            int ring_in_sq = ring_in * ring_in;
            int ring_out_sq = ring_out * ring_out;
            int eaten_this_tick = 0;

            // 0. Comprobar si está RODEADO de bloques especiales -> ¡rompe el cerco y se los traga!
            int special_dirs = 0, valid_dirs = 0;
            for (int k = 0; k < 6; ++k) {
                bool found_sp = false, dir_valid = false;
                for (int sd = 1; sd <= horizon_r + 2; ++sd) {
                    int tx = x + DIR6[k][0] * sd, ty = y + DIR6[k][1] * sd, tz = z + DIR6[k][2] * sd;
                    if (!c.in_bounds(tx, ty, tz)) break;
                    dir_valid = true;
                    if (is_special_block(c.grid[c.idx(tx, ty, tz)])) { found_sp = true; break; }
                }
                if (dir_valid) { ++valid_dirs; if (found_sp) ++special_dirs; }
            }
            bool eat_specials = (valid_dirs > 0 && special_dirs >= std::max(4, valid_dirs - 1));

            // 1. Mantener Horizonte de sucesos y absorber lo que entre
            for (int dy = -horizon_r; dy <= horizon_r; ++dy) {
                int py = y + dy;
                if ((unsigned)py >= (unsigned)c.sy) continue;
                for (int dz = -horizon_r; dz <= horizon_r; ++dz) {
                    int pz = z + dz;
                    if ((unsigned)pz >= (unsigned)c.sz) continue;
                    for (int dx = -horizon_r; dx <= horizon_r; ++dx) {
                        int dsq = dx*dx + dy*dy + dz*dz;
                        if (dsq == 0 || dsq > horizon_r_sq) continue;
                        int px = x + dx;
                        if ((unsigned)px >= (unsigned)c.sx) continue;
                        int ni = c.idx(px, py, pz);
                        uint8_t nmat = c.grid[ni];
                        if (nmat == E_VOID) continue;
                        if (is_special_block(nmat) && !eat_specials) continue;
                        if (nmat != E_EMPTY && !is_blackhole_part(nmat)) {
                            c.record_bh_eaten(nmat);
                            ++eaten_this_tick;
                        }
                        if (nmat != E_EVENT_HORIZON) {
                            c.grid[ni] = E_EVENT_HORIZON;
                            c.seed[ni] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
                            c.aux[ni] = 0; c.temp[ni] = -260.0f; ev.dirty = true;
                        }
                        c.life[ni] = 6; c.updated[ni] = 1; c.mark_layer_near(py);
                    }
                }
            }

            // 2. Anillo de Einstein + Disco de acreción Gargantúa (LIGHT_BLOCK)
            for (int dz = -ring_out; dz <= ring_out; ++dz) {
                int pz = z + dz;
                if ((unsigned)pz >= (unsigned)c.sz) continue;
                for (int dx = -ring_out; dx <= ring_out; ++dx) {
                    int px = x + dx;
                    if ((unsigned)px >= (unsigned)c.sx) continue;
                    int d2 = dx*dx + dz*dz;
                    if (d2 >= ring_in_sq && d2 <= ring_out_sq) {
                        int li = c.idx(px, y, pz);
                        uint8_t lm = c.grid[li];
                        if (lm == E_EMPTY) {
                            c.grid[li] = E_LIGHT_BLOCK; c.aux[li] = 1; c.life[li] = 6;
                            c.seed[li] = static_cast<uint8_t>((dx * 17 + dz * 31 + c.tick_counter * 13) & 0xFF);
                            c.temp[li] = 220.0f; c.updated[li] = 1; c.mark_layer_near(y); ev.dirty = true;
                        } else if (lm == E_LIGHT_BLOCK) {
                            c.aux[li] = 1; c.life[li] = 6;
                        }
                    }
                }
            }
            for (int dy = -ring_in - 1; dy <= ring_in + 1; ++dy) {
                if (dy == 0) continue;
                int py = y + dy;
                if ((unsigned)py >= (unsigned)c.sy) continue;
                for (int dx = -ring_in - 1; dx <= ring_in + 1; ++dx) {
                    int px = x + dx;
                    if ((unsigned)px >= (unsigned)c.sx) continue;
                    int d2 = dx*dx + dy*dy;
                    if (d2 >= ring_in_sq && d2 <= (ring_in + 1) * (ring_in + 1)) {
                        int hi = c.idx(px, py, z);
                        uint8_t hm = c.grid[hi];
                        if (hm == E_EMPTY) {
                            c.grid[hi] = E_LIGHT_BLOCK; c.aux[hi] = 2; c.life[hi] = 6;
                            c.seed[hi] = static_cast<uint8_t>((dx * 23 + dy * 19 + c.tick_counter * 11) & 0xFF);
                            c.temp[hi] = 260.0f; c.updated[hi] = 1; c.mark_layer_near(py); ev.dirty = true;
                        } else if (hm == E_LIGHT_BLOCK) {
                            c.aux[hi] = 2; c.life[hi] = 6;
                        }
                    }
                }
            }

            // 3. Succión cercana determinista (chupa TODO: móviles + sólidos, y especiales si rodeado)
            int near_r = horizon_r + 3;
            int near_r_sq = near_r * near_r;
            for (int dy = -near_r; dy <= near_r; ++dy) {
                int py = y + dy;
                if ((unsigned)py >= (unsigned)c.sy) continue;
                for (int dz = -near_r; dz <= near_r; ++dz) {
                    int pz = z + dz;
                    if ((unsigned)pz >= (unsigned)c.sz) continue;
                    for (int dx = -near_r; dx <= near_r; ++dx) {
                        int dsq = dx*dx + dy*dy + dz*dz;
                        if (dsq <= horizon_r_sq || dsq > near_r_sq) continue;
                        int px = x + dx;
                        if ((unsigned)px >= (unsigned)c.sx) continue;
                        int pi = c.idx(px, py, pz);
                        uint8_t pmat = c.grid[pi];
                        if (pmat == E_EMPTY || c.updated[pi] != 0 || is_blackhole_part(pmat)) continue;
                        if (is_special_block(pmat) && !eat_specials) continue;
                        if (is_mobile_cell(c, pmat, pi) || rng.next_f() < 0.28f) {
                            if (pull_cell_step(c, pi, px, py, pz, -signi_fast(dx), -signi_fast(dy), -signi_fast(dz), true, ev)) {
                                if (c.grid[pi] == E_EMPTY) ++eaten_this_tick;
                            }
                        }
                    }
                }
            }

            // 4. Pozo gravitacional 3D de largo alcance
            int radius = 8 + level * 2;
            int r_sq = radius * radius;
            int samples = 160 + level * 35;
            for (int s = 0; s < samples; ++s) {
                int dx = rng.range(-radius, radius), dy = rng.range(-radius, radius), dz = rng.range(-radius, radius);
                int dsq = dx*dx + dy*dy + dz*dz;
                if (dsq <= near_r_sq || dsq > r_sq) continue;
                int px = x + dx, py = y + dy, pz = z + dz;
                if (!c.in_bounds(px, py, pz)) continue;
                int pi = c.idx(px, py, pz);
                uint8_t pmat = c.grid[pi];
                if (pmat == E_EMPTY || c.updated[pi] != 0 || is_blackhole_part(pmat)) continue;
                if (is_special_block(pmat) && !eat_specials) continue;
                if (is_mobile_cell(c, pmat, pi) || rng.next_f() < 0.14f) {
                    pull_cell_step(c, pi, px, py, pz, -signi_fast(dx), -signi_fast(dy), -signi_fast(dz), true, ev);
                }
            }

            // 5. Ciclo de vida: CRECE si come materia, MUERE EXPLOTANDO si no!
            if (eaten_this_tick > 0) {
                int gain = std::min(28, eaten_this_tick * 4);
                int nl = int(c.life[i]) + gain;
                if (nl >= 250 && level < 5) {
                    c.aux[i] = static_cast<uint8_t>(level + 1);
                    c.life[i] = 195;
                    ev.dirty = true;
                    ev.sfx_mask |= 2;
                } else {
                    c.life[i] = static_cast<uint8_t>(std::min(255, nl));
                }
            } else if (c.reactions_enabled && (c.tick_counter & 1) == 0) {
                if (c.life[i] <= 2) {
                    explode_blackhole(c, x, y, z, level, rng, ev);
                    return;
                }
                c.life[i] -= 1;
            }
            return;
        }
        if (mat == E_GPUMP) {
            uint8_t mode = c.aux[i];
            if (mode == 3 && !has_powered_neighbor(c, x, y, z)) return;
            if (mode == 1 || mode == 3) {
                for (int dy = 11; dy >= 1; --dy) {
                    int py = y + dy;
                    if (py >= c.sy - 1) continue;
                    for (int dx = -1; dx <= 1; ++dx) {
                        for (int dz = -1; dz <= 1; ++dz) {
                            int px = x + dx, pz = z + dz;
                            if (!c.in_bounds(px, py, pz)) continue;
                            int pi = c.idx(px, py, pz);
                            if (c.updated[pi] != 0 || !is_mobile_cell(c, c.grid[pi], pi)) continue;
                            int ti = c.idx(px, py + 1, pz);
                            if (c.grid[ti] == E_EMPTY) { c.move_cell(pi, ti, py + 1, ev); ev.m_gravity += 1; }
                        }
                    }
                }
                return;
            }
            for (int s = 0; s < 84; ++s) {
                int dx = rng.range(-6, 6), dy = rng.range(-6, 6), dz = rng.range(-6, 6);
                if ((dx == 0 && dy == 0 && dz == 0) || dx*dx + dy*dy + dz*dz > 36) continue;
                int px = x + dx, py = y + dy, pz = z + dz;
                if (!c.in_bounds(px, py, pz)) continue;
                int pi = c.idx(px, py, pz);
                if (c.updated[pi] != 0 || !is_mobile_cell(c, c.grid[pi], pi)) continue;
                int sx_s = (mode == 2 ? signi_fast(dx) : -signi_fast(dx));
                int sy_s = (mode == 2 ? signi_fast(dy) : -signi_fast(dy));
                int sz_s = (mode == 2 ? signi_fast(dz) : -signi_fast(dz));
                if (pull_cell_step(c, pi, px, py, pz, sx_s, sy_s, sz_s, false, ev)) ev.m_gravity += 1;
            }
        } else if (mat == E_MAGNET) {
            bool repel = (c.aux[i] == 1);
            for (int dy = -8; dy <= 8; ++dy) {
                if (dy == 0) continue;
                int py = y + dy;
                if ((unsigned)py >= (unsigned)c.sy) continue;
                int pi = c.idx(x, py, z);
                if (c.updated[pi] == 0 && (g_lut.magnetic[c.grid[pi]] || (c.matter_flags && c.matter_flags[pi] != 0))) {
                    int ty = py + (repel ? signi_fast(dy) : -signi_fast(dy));
                    if ((unsigned)ty < (unsigned)c.sy && c.grid[c.idx(x, ty, z)] == E_EMPTY) {
                        c.move_cell(pi, c.idx(x, ty, z), ty, ev); ev.m_magnet += 1;
                    }
                }
            }
            for (int s = 0; s < 96; ++s) {
                int dx = rng.range(-8, 8), dy = rng.range(-8, 8), dz = rng.range(-8, 8);
                if ((dx == 0 && dy == 0 && dz == 0) || dx*dx + dy*dy + dz*dz > 64) continue;
                int px = x + dx, py = y + dy, pz = z + dz;
                if (!c.in_bounds(px, py, pz)) continue;
                int pi = c.idx(px, py, pz);
                if (c.updated[pi] != 0 || (!g_lut.magnetic[c.grid[pi]] && !(c.matter_flags && c.matter_flags[pi] != 0))) continue;
                int sx_s = (repel ? signi_fast(dx) : -signi_fast(dx));
                int sy_s = (repel ? signi_fast(dy) : -signi_fast(dy));
                int sz_s = (repel ? signi_fast(dz) : -signi_fast(dz));
                if (pull_cell_step(c, pi, px, py, pz, sx_s, sy_s, sz_s, false, ev)) ev.m_magnet += 1;
            }
        } else if (mat == E_ANTI_VOID) {
            int level = c.aux[i] < 1 ? 1 : (c.aux[i] > 5 ? 5 : int(c.aux[i]));
            c.aux[i] = static_cast<uint8_t>(level);
            if (c.life[i] == 0) c.life[i] = 180;
            int horizon_r = (level == 1) ? 1 : (level <= 3 ? 2 : 3);
            int horizon_r_sq = horizon_r * horizon_r;
            int ring_in = horizon_r + 1, ring_out = horizon_r + 2;
            int eaten = 0;
            int sp_dirs = 0, val_dirs = 0;
            for (int k = 0; k < 6; ++k) {
                bool fsp = false, okd = false;
                for (int sd = 1; sd <= horizon_r + 2; ++sd) {
                    int tx = x + DIR6[k][0] * sd, ty = y + DIR6[k][1] * sd, tz = z + DIR6[k][2] * sd;
                    if (!c.in_bounds(tx, ty, tz)) break;
                    okd = true;
                    if (is_special_block(c.grid[c.idx(tx, ty, tz)])) { fsp = true; break; }
                }
                if (okd) { ++val_dirs; if (fsp) ++sp_dirs; }
            }
            bool eat_sp = (val_dirs > 0 && sp_dirs >= std::max(4, val_dirs - 1));
            for (int dy = -horizon_r; dy <= horizon_r; ++dy) {
                int py = y + dy; if ((unsigned)py >= (unsigned)c.sy) continue;
                for (int dz = -horizon_r; dz <= horizon_r; ++dz) {
                    int pz = z + dz; if ((unsigned)pz >= (unsigned)c.sz) continue;
                    for (int dx = -horizon_r; dx <= horizon_r; ++dx) {
                        int dsq = dx*dx + dy*dy + dz*dz;
                        if (dsq == 0 || dsq > horizon_r_sq) continue;
                        int px = x + dx; if ((unsigned)px >= (unsigned)c.sx) continue;
                        int ni = c.idx(px, py, pz);
                        uint8_t nm = c.grid[ni];
                        if (nm == E_ANTI_VOID || nm == E_VOID) continue;
                        if (is_special_block(nm) && !eat_sp) continue;
                        if (nm != E_EMPTY && !is_blackhole_part(nm)) { c.record_bh_eaten(nm); ++eaten; }
                        c.grid[ni] = E_EVENT_HORIZON; c.aux[ni] = 1; c.life[ni] = 6;
                        if (c.matter_flags) c.matter_flags[ni] = 0;
                        c.updated[ni] = 1; c.mark_layer_near(py); ev.dirty = true;
                    }
                }
            }
            for (int dz = -ring_out; dz <= ring_out; ++dz) {
                int pz = z + dz; if ((unsigned)pz >= (unsigned)c.sz) continue;
                for (int dx = -ring_out; dx <= ring_out; ++dx) {
                    int px = x + dx; if ((unsigned)px >= (unsigned)c.sx) continue;
                    int d2 = dx*dx + dz*dz;
                    if (d2 >= ring_in*ring_in && d2 <= ring_out*ring_out) {
                        int li = c.idx(px, y, pz);
                        if (c.grid[li] == E_EMPTY || c.grid[li] == E_LIGHT_BLOCK) {
                            c.grid[li] = E_LIGHT_BLOCK; c.aux[li] = 3; c.life[li] = 6;
                            if (c.matter_flags) c.matter_flags[li] = 0;
                            c.seed[li] = static_cast<uint8_t>((dx * 19 + dz * 29 + c.tick_counter * 15) & 0xFF);
                            c.updated[li] = 1; c.mark_layer_near(y); ev.dirty = true;
                        }
                    }
                }
            }
            int near_r = horizon_r + 3, near_r_sq = near_r * near_r;
            for (int dy = -near_r; dy <= near_r; ++dy) {
                int py = y + dy; if ((unsigned)py >= (unsigned)c.sy) continue;
                for (int dz = -near_r; dz <= near_r; ++dz) {
                    int pz = z + dz; if ((unsigned)pz >= (unsigned)c.sz) continue;
                    for (int dx = -near_r; dx <= near_r; ++dx) {
                        int dsq = dx*dx + dy*dy + dz*dz;
                        if (dsq <= horizon_r_sq || dsq > near_r_sq) continue;
                        int px = x + dx; if ((unsigned)px >= (unsigned)c.sx) continue;
                        int pi = c.idx(px, py, pz);
                        uint8_t pm = c.grid[pi];
                        if (pm == E_EMPTY || c.updated[pi] != 0 || is_blackhole_part(pm)) continue;
                        if (is_special_block(pm) && !eat_sp) continue;
                        if (is_mobile_cell(c, pm, pi) || rng.next_f() < 0.25f) {
                            if (pull_cell_step(c, pi, px, py, pz, -signi_fast(dx), -signi_fast(dy), -signi_fast(dz), true, ev)) {
                                if (c.grid[pi] == E_EMPTY) ++eaten;
                            }
                        }
                    }
                }
            }
            if (eaten > 0) {
                int nl = int(c.life[i]) + std::min(26, eaten * 4);
                if (nl >= 250 && level < 5) { c.aux[i] = static_cast<uint8_t>(level + 1); c.life[i] = 195; ev.sfx_mask |= 2; ev.dirty = true; }
                else c.life[i] = static_cast<uint8_t>(std::min(255, nl));
            } else if (c.reactions_enabled && (c.tick_counter & 1) == 0) {
                if (c.life[i] <= 2) { explode_anti_blackhole(c, x, y, z, level, rng, ev); return; }
                c.life[i] -= 1;
            }
        } else if (mat == E_ROTARY_MOTOR) {
            if ((c.tick_counter % 6) != 0 || !has_powered_neighbor(c, x, y, z)) return;
            int mode = c.aux[i] % 6, axis = mode % 3;
            bool ccw = mode >= 3;
            constexpr int MAX_R = 6;
            struct CellSave { int x, y, z, idx; uint8_t mat, seed, life, aux, anti; float temp; };
            std::vector<CellSave> moving;
            std::vector<int> qx{x}, qy{y}, qz{z};
            std::vector<int> vis_idx{i};
            auto is_vis = [&](int idx_v) {
                for (int v : vis_idx) if (v == idx_v) return true;
                return false;
            };
            size_t head = 0;
            while (head < qx.size() && moving.size() < 120) {
                int cx2 = qx[head], cy2 = qy[head], cz2 = qz[head]; ++head;
                for (int k = 0; k < 6; ++k) {
                    int nx = cx2 + DIR6[k][0], ny = cy2 + DIR6[k][1], nz = cz2 + DIR6[k][2];
                    if (!c.in_bounds(nx, ny, nz)) continue;
                    if (std::abs(nx - x) > MAX_R || std::abs(ny - y) > MAX_R || std::abs(nz - z) > MAX_R) continue;
                    int ni = c.idx(nx, ny, nz);
                    if (is_vis(ni)) continue;
                    uint8_t nm = c.grid[ni];
                    if (nm == E_EMPTY || nm == E_BATTERY || nm == E_SWITCH || nm == E_ROTARY_MOTOR || is_blackhole_part(nm)) continue;
                    vis_idx.push_back(ni);
                    qx.push_back(nx); qy.push_back(ny); qz.push_back(nz);
                    moving.push_back({nx, ny, nz, ni, nm, c.seed[ni], c.life[ni], c.aux[ni], c.matter_flags ? c.matter_flags[ni] : uint8_t(0), c.temp[ni]});
                }
            }
            if (moving.empty()) return;
            std::vector<std::array<int, 3>> dests;
            dests.reserve(moving.size());
            for (const auto &it : moving) {
                int dx = it.x - x, dy = it.y - y, dz = it.z - z;
                int rx = dx, ry = dy, rz = dz;
                if (axis == 0) { rx = ccw ? dz : -dz; rz = ccw ? -dx : dx; }
                else if (axis == 1) { ry = ccw ? dz : -dz; rz = ccw ? -dy : dy; }
                else { rx = ccw ? dy : -dy; ry = ccw ? -dx : dx; }
                int tx = x + rx, ty = y + ry, tz = z + rz;
                if (!c.in_bounds(tx, ty, tz)) return;
                int di = c.idx(tx, ty, tz);
                if (c.grid[di] != E_EMPTY && !is_vis(di)) return;
                dests.push_back({tx, ty, tz});
            }
            for (const auto &it : moving) {
                c.grid[it.idx] = E_EMPTY; c.life[it.idx] = 0; c.aux[it.idx] = 0; c.temp[it.idx] = AMBIENT_TEMP;
                if (c.matter_flags) c.matter_flags[it.idx] = 0;
            }
            for (size_t k = 0; k < moving.size(); ++k) {
                const auto &it = moving[k];
                int di = c.idx(dests[k][0], dests[k][1], dests[k][2]);
                c.grid[di] = it.mat; c.seed[di] = it.seed; c.life[di] = it.life; c.aux[di] = it.aux; c.temp[di] = it.temp;
                if (c.matter_flags) c.matter_flags[di] = it.anti;
                c.updated[di] = 1; c.mark_layer_near(dests[k][1]);
            }
            ev.codex_mask |= 4; ev.dirty = true;
        } else if (mat == E_STAR_CORE) {
            c.seed[i] = static_cast<uint8_t>(rng.next_u32() & 0xFF);
            c.temp[i] = 2800.0f; ev.dirty = true;
            if (c.life[i] == 0) c.life[i] = 220;
            bool fused_h = false;
            for (int dy = -3; dy <= 3; ++dy) {
                int py = y + dy; if ((unsigned)py >= (unsigned)c.sy) continue;
                for (int dz = -3; dz <= 3; ++dz) {
                    int pz = z + dz; if ((unsigned)pz >= (unsigned)c.sz) continue;
                    for (int dx = -3; dx <= 3; ++dx) {
                        int dsq = dx*dx + dy*dy + dz*dz;
                        if (dsq == 0 || dsq > 9) continue;
                        int px = x + dx; if ((unsigned)px >= (unsigned)c.sx) continue;
                        int pi = c.idx(px, py, pz);
                        if (c.grid[pi] == CHEM_BASE + 1 && c.reactions_enabled) {
                            if (dsq <= 2) {
                                c.grid[pi] = CHEM_BASE + 2; c.temp[pi] = 1800.0f; c.updated[pi] = 1;
                                fused_h = true; ev.m_star += 1;
                            } else {
                                pull_cell_step(c, pi, px, py, pz, -signi_fast(dx), -signi_fast(dy), -signi_fast(dz), false, ev);
                            }
                        }
                    }
                }
            }
            if (rng.next_f() < 0.14f) {
                int d = int(rng.next_u32() % 6);
                int nx = x + DIR6[d][0], ny = y + DIR6[d][1], nz = z + DIR6[d][2];
                if (c.in_bounds(nx, ny, nz) && c.grid[c.idx(nx, ny, nz)] == E_EMPTY) {
                    c.set_voxel(nx, ny, nz, E_PHOTON, d, rng, ev); c.updated[c.idx(nx, ny, nz)] = 1;
                }
            }
            if (fused_h) c.life[i] = static_cast<uint8_t>(std::min(255, int(c.life[i]) + 18));
            else if (c.reactions_enabled && (c.tick_counter & 1) == 0) {
                if (c.life[i] <= 2) {
                    queue_exp(ev, x, y, z, 5);
                    c.set_voxel(x, y, z, E_VOID, 2, rng, ev);
                    c.life[i] = 200; ev.m_star += 1; ev.codex_mask |= 8;
                    return;
                }
                c.life[i] -= 1;
            }
        } else if (mat == E_PLANET_CORE) {
            bool pulled = false;
            constexpr int INNER_R = 7;
            constexpr int INNER_R_SQ = INNER_R * INNER_R;
            for (int dy = -INNER_R; dy <= INNER_R; ++dy) {
                int py = y + dy; if ((unsigned)py >= (unsigned)c.sy || c.layer_active[py] == 0) continue;
                for (int dz = -INNER_R; dz <= INNER_R; ++dz) {
                    int pz = z + dz; if ((unsigned)pz >= (unsigned)c.sz) continue;
                    for (int dx = -INNER_R; dx <= INNER_R; ++dx) {
                        int dsq = dx*dx + dy*dy + dz*dz;
                        if (dsq <= 1 || dsq > INNER_R_SQ) continue;
                        int px = x + dx; if ((unsigned)px >= (unsigned)c.sx) continue;
                        int pi = c.idx(px, py, pz);
                        if (c.grid[pi] == E_EMPTY || c.updated[pi] != 0 || !is_mobile_cell(c, c.grid[pi], pi)) continue;
                        if (pull_cell_step(c, pi, px, py, pz, -signi_fast(dx), -signi_fast(dy), -signi_fast(dz), false, ev)) pulled = true;
                    }
                }
            }
            for (int s = 0; s < 140; ++s) {
                int dx = rng.range(-13, 13), dy = rng.range(-13, 13), dz = rng.range(-13, 13);
                int dsq = dx*dx + dy*dy + dz*dz;
                if (dsq <= INNER_R_SQ || dsq > 169) continue;
                int px = x + dx, py = y + dy, pz = z + dz;
                if (!c.in_bounds(px, py, pz)) continue;
                int pi = c.idx(px, py, pz);
                if (c.grid[pi] == E_EMPTY || c.updated[pi] != 0 || !is_mobile_cell(c, c.grid[pi], pi)) continue;
                if (pull_cell_step(c, pi, px, py, pz, -signi_fast(dx), -signi_fast(dy), -signi_fast(dz), false, ev)) pulled = true;
            }
            if (pulled) ev.codex_mask |= 16;
        } else if (mat == E_THRUSTER) {
            bool powered = has_powered_neighbor(c, x, y, z);
            int fuel_idx = -1;
            for (int k = 0; k < 6; ++k) {
                int nx = x + DIR6[k][0], ny = y + DIR6[k][1], nz = z + DIR6[k][2];
                if (!c.in_bounds(nx, ny, nz)) continue;
                int ni = c.idx(nx, ny, nz);
                uint8_t nm = c.grid[ni];
                if (nm == E_FIRE || nm == E_PLASMA) powered = true;
                else if (nm == CHEM_BASE + 1 || nm == CHEM_BASE + 8 || nm == E_OIL) fuel_idx = ni;
            }
            if (!powered) return;
            int d = c.aux[i] % 6;
            int fx = DIR6[d][0], fy = DIR6[d][1], fz = DIR6[d][2];
            for (int dist = 1; dist <= 3; ++dist) {
                int ex = x - fx * dist, ey = y - fy * dist, ez = z - fz * dist;
                if (c.in_bounds(ex, ey, ez) && c.grid[c.idx(ex, ey, ez)] == E_EMPTY) {
                    c.set_voxel(ex, ey, ez, (fuel_idx >= 0 && dist == 1) ? E_PLASMA : E_FIRE, -1, rng, ev);
                    c.updated[c.idx(ex, ey, ez)] = 1;
                }
            }
            if (fuel_idx >= 0 && rng.next_f() < 0.25f) { c.grid[fuel_idx] = E_EMPTY; c.life[fuel_idx] = 0; ev.dirty = true; }
            ev.codex_mask |= 32;
            if ((c.tick_counter & 1) == 0) {
                std::vector<std::array<int, 3>> chain;
                chain.push_back({x, y, z});
                for (int sk = 1; sk <= 5; ++sk) {
                    int px = x + fx * sk, py = y + fy * sk, pz = z + fz * sk;
                    if (!c.in_bounds(px, py, pz)) return;
                    uint8_t pm = c.grid[c.idx(px, py, pz)];
                    if (pm == E_EMPTY) {
                        for (int ci = static_cast<int>(chain.size()) - 1; ci >= 0; --ci) {
                            int ox2 = chain[ci][0], oy2 = chain[ci][1], oz2 = chain[ci][2];
                            c.move_cell(c.idx(ox2, oy2, oz2), c.idx(ox2 + fx, oy2 + fy, oz2 + fz), oy2 + fy, ev);
                        }
                        return;
                    }
                    if (is_blackhole_part(pm)) return;
                    chain.push_back({px, py, pz});
                }
            }
        }
    }

    // ------------------------------------------------------------------------
    // Método 1: step_simulation(params: Dictionary) -> Dictionary
    // ------------------------------------------------------------------------
    GDVariant step_simulation(const GDDictionary &params) {
        sync_custom_luts(params);
        int sx = static_cast<int>(dict_get_int(params, "size_x", 32));
        int sy = static_cast<int>(dict_get_int(params, "size_y", 32));
        int sz = static_cast<int>(dict_get_int(params, "size_z", 32));
        int total = sx * sy * sz;

        GDVariant v_grid{}, v_seed{}, v_life{}, v_aux{}, v_temp{}, v_layer{}, v_exps{}, v_stomach{}, v_mflags{};
        dict_get_variant(params, "grid", v_grid);
        dict_get_variant(params, "color_seed", v_seed);
        dict_get_variant(params, "life", v_life);
        dict_get_variant(params, "aux_data", v_aux);
        dict_get_variant(params, "temp", v_temp);
        dict_get_variant(params, "layer_active", v_layer);
        bool has_exps = dict_get_variant(params, "pending_explosions", v_exps);
        bool has_stomach = dict_get_variant(params, "bh_stomach", v_stomach);
        bool has_mflags = dict_get_variant(params, "matter_flags", v_mflags) &&
                          g_api.variant_get_type(&v_mflags) == GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY &&
                          variant_packed_size(v_mflags) >= total;

        GDPacked p_grid{}, p_seed{}, p_life{}, p_aux{}, p_temp{}, p_layer{}, p_mflags{};
        g_api.to_pba(&p_grid, &v_grid); g_api.variant_destroy(&v_grid);
        g_api.to_pba(&p_seed, &v_seed); g_api.variant_destroy(&v_seed);
        g_api.to_pba(&p_life, &v_life); g_api.variant_destroy(&v_life);
        g_api.to_pba(&p_aux, &v_aux);   g_api.variant_destroy(&v_aux);
        g_api.to_pf32(&p_temp, &v_temp); g_api.variant_destroy(&v_temp);
        g_api.to_pba(&p_layer, &v_layer); g_api.variant_destroy(&v_layer);
        std::vector<uint8_t> fallback_mflags;
        if (has_mflags) {
            g_api.to_pba(&p_mflags, &v_mflags);
            g_api.variant_destroy(&v_mflags);
        } else {
            if (g_api.variant_get_type(&v_mflags) != GDEXTENSION_VARIANT_TYPE_NIL) g_api.variant_destroy(&v_mflags);
            fallback_mflags.assign(total, 0);
        }

        int32_t stomach_buf[256] = {};
        if (has_stomach && g_api.variant_get_type(&v_stomach) == GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY) {
            int64_t n_st = variant_packed_size(v_stomach);
            if (n_st >= 256) {
                GDPacked p_st{};
                g_api.to_pi32(&p_st, &v_stomach);
                std::memcpy(stomach_buf, g_api.pi32_index_const(&p_st, 0), 256 * sizeof(int32_t));
                g_api.dtor_pi32(&p_st);
            }
        }
        if (has_stomach) g_api.variant_destroy(&v_stomach);

        if (static_cast<int>(updated.size()) != total) updated.resize(total);
        std::memset(updated.data(), 0, total);

        SimCtx c{};
        c.sx = sx; c.sy = sy; c.sz = sz;
        c.stride_y = sx * sz;
        c.total = total;
        c.tick_counter = static_cast<int>(dict_get_int(params, "tick_counter", 1));
        c.gravity_dir = static_cast<int>(dict_get_int(params, "gravity_dir", -1));
        c.voxel_count = static_cast<int>(dict_get_int(params, "voxel_count", 0));
        c.reactions_enabled = dict_get_bool(params, "reactions_enabled", true);
        c.thermal_view = dict_get_bool(params, "thermal_view", false);
        c.night_mode = dict_get_bool(params, "night_mode", false);
        c.grid = g_api.pba_index(&p_grid, 0);
        c.seed = g_api.pba_index(&p_seed, 0);
        c.life = g_api.pba_index(&p_life, 0);
        c.aux = g_api.pba_index(&p_aux, 0);
        c.temp = g_api.pf32_index(&p_temp, 0);
        c.layer_active = g_api.pba_index(&p_layer, 0);
        c.matter_flags = has_mflags ? g_api.pba_index(&p_mflags, 0) : fallback_mflags.data();
        c.updated = updated.data();
        c.bh_stomach = stomach_buf;

        TickEvents total_ev;
        float exp_intensity = 0.0f;
        uint64_t tick_seed = (++rng_counter) * 0x9E3779B97F4A7C15ULL ^ static_cast<uint64_t>(c.tick_counter * 1315423911ULL);
        FastRNG main_rng(tick_seed);

        // 0. Explosiones pendientes del tick anterior
        if (has_exps && g_api.variant_get_type(&v_exps) == GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY) {
            int64_t n_ints = variant_packed_size(v_exps);
            if (n_ints >= 4) {
                GDPacked p_ex{};
                g_api.to_pi32(&p_ex, &v_exps);
                const int32_t *ex = g_api.pi32_index_const(&p_ex, 0);
                int max_r = 0;
                for (int64_t k = 0; k + 3 < n_ints; k += 4) {
                    int r = ex[k + 3];
                    if (r > max_r) max_r = r;
                    detonate_at(c, ex[k], ex[k + 1], ex[k + 2], r, main_rng, total_ev);
                }
                g_api.dtor_pi32(&p_ex);
                if (max_r >= 4) {
                    exp_intensity = (max_r >= 5) ? 1.3f : 1.0f;
                    total_ev.sfx_mask |= 1;
                } else if (max_r > 0) {
                    exp_intensity = 0.35f;
                    total_ev.sfx_mask |= 2;
                }
            }
        }
        if (has_exps) g_api.variant_destroy(&v_exps);

        bool flip_x = (c.tick_counter & 1) == 1;
        bool flip_z = ((c.tick_counter >> 1) & 1) == 1;
        bool do_thermo = (c.tick_counter & 1) == 0;

        // 1. Termodinámica paralela en OpenMP (doble buffer sin carreras de datos)
        if (do_thermo && c.reactions_enabled) {
            if (static_cast<int>(temp_next.size()) != total) temp_next.resize(total);
            bool thermo_dirty = false;

            #pragma omp parallel for schedule(dynamic, 2) reduction(||:thermo_dirty) if(total >= 49152)
            for (int y = 0; y < sy; ++y) {
                if (c.layer_active[y] == 0) continue;
                int y_base = y * c.stride_y;
                for (int z = 0; z < sz; ++z) {
                    int row_base = y_base + z * sx;
                    for (int x = 0; x < sx; ++x) {
                        int i = row_base + x;
                        uint8_t mat = c.grid[i];
                        if (mat == E_EMPTY) { temp_next[i] = AMBIENT_TEMP; continue; }
                        float t = c.temp[i];
                        float acc = t;
                        float cond = g_lut.conductivity[mat];
                        // Intercambio simétrico con los 6 vecinos (conserva energía y es 100% paralelo)
                        if (x > 0) {
                            int ni = i - 1; uint8_t nm = c.grid[ni];
                            if (nm != E_EMPTY) {
                                float diff = c.temp[ni] - t;
                                if (std::fabs(diff) > 1.5f) {
                                    acc += diff * std::min(cond, g_lut.conductivity[nm]) * 0.28f;
                                    if (c.thermal_view || t > 450.0f || c.temp[ni] > 450.0f) thermo_dirty = true;
                                }
                            }
                        }
                        if (x + 1 < sx) {
                            int ni = i + 1; uint8_t nm = c.grid[ni];
                            if (nm != E_EMPTY) {
                                float diff = c.temp[ni] - t;
                                if (std::fabs(diff) > 1.5f) {
                                    acc += diff * std::min(cond, g_lut.conductivity[nm]) * 0.28f;
                                    if (c.thermal_view || t > 450.0f || c.temp[ni] > 450.0f) thermo_dirty = true;
                                }
                            }
                        }
                        if (z > 0) {
                            int ni = i - sx; uint8_t nm = c.grid[ni];
                            if (nm != E_EMPTY) {
                                float diff = c.temp[ni] - t;
                                if (std::fabs(diff) > 1.5f) {
                                    acc += diff * std::min(cond, g_lut.conductivity[nm]) * 0.28f;
                                    if (c.thermal_view || t > 450.0f || c.temp[ni] > 450.0f) thermo_dirty = true;
                                }
                            }
                        }
                        if (z + 1 < sz) {
                            int ni = i + sx; uint8_t nm = c.grid[ni];
                            if (nm != E_EMPTY) {
                                float diff = c.temp[ni] - t;
                                if (std::fabs(diff) > 1.5f) {
                                    acc += diff * std::min(cond, g_lut.conductivity[nm]) * 0.28f;
                                    if (c.thermal_view || t > 450.0f || c.temp[ni] > 450.0f) thermo_dirty = true;
                                }
                            }
                        }
                        if (y > 0) {
                            int ni = i - c.stride_y; uint8_t nm = c.grid[ni];
                            if (nm != E_EMPTY) {
                                float diff = c.temp[ni] - t;
                                if (std::fabs(diff) > 1.5f) {
                                    acc += diff * std::min(cond, g_lut.conductivity[nm]) * 0.28f;
                                    if (c.thermal_view || t > 450.0f || c.temp[ni] > 450.0f) thermo_dirty = true;
                                }
                            }
                        }
                        if (y + 1 < sy) {
                            int ni = i + c.stride_y; uint8_t nm = c.grid[ni];
                            if (nm != E_EMPTY) {
                                float diff = c.temp[ni] - t;
                                if (std::fabs(diff) > 1.5f) {
                                    acc += diff * std::min(cond, g_lut.conductivity[nm]) * 0.28f;
                                    if (c.thermal_view || t > 450.0f || c.temp[ni] > 450.0f) thermo_dirty = true;
                                }
                            }
                        }
                        if (std::fabs(acc - AMBIENT_TEMP) > 2.5f && mat != E_LAVA && mat != E_FIRE && mat != E_NITROGEN) {
                            acc = acc + (AMBIENT_TEMP - acc) * 0.008f;
                        }
                        temp_next[i] = clampf_fast(acc, -270.0f, 3000.0f);
                    }
                }
            }
            if (thermo_dirty) total_ev.dirty = true;

            // Copiar temperaturas actualizadas solo en capas activas
            #pragma omp parallel for schedule(static) if(total >= 49152)
            for (int y = 0; y < sy; ++y) {
                if (c.layer_active[y] == 0) continue;
                std::memcpy(c.temp + y * c.stride_y, temp_next.data() + y * c.stride_y, c.stride_y * sizeof(float));
            }
        }

        // 2. Pasada 1: Sólidos, polvos, líquidos, electrónica, química 118
        // En mapas grandes (>= 48 en X y Z) usamos bloques 16x16 en tablero de ajedrez 4-fases en paralelo (0 carreras!)
        bool has_pass2 = false;
        std::vector<int> deferred_long_range;

        int y_start = (c.gravity_dir <= 0) ? 0 : (sy - 1);
        int y_end   = (c.gravity_dir <= 0) ? sy : -1;
        int y_step  = (c.gravity_dir <= 0) ? 1 : -1;

        constexpr int TILE = 16;
        bool use_parallel_tiles = (sx >= 48 && sz >= 48);

        if (use_parallel_tiles) {
            int ntx = (sx + TILE - 1) / TILE;
            int ntz = (sz + TILE - 1) / TILE;

            for (int phase = 0; phase < 4; ++phase) {
                int px_mod = phase & 1;
                int pz_mod = (phase >> 1) & 1;

                // Construir lista de tiles de esta fase
                std::vector<std::pair<int, int>> tiles;
                for (int tz = pz_mod; tz < ntz; tz += 2) {
                    for (int tx = px_mod; tx < ntx; tx += 2) {
                        tiles.emplace_back(tx, tz);
                    }
                }
                int n_tiles = static_cast<int>(tiles.size());
                std::vector<TickEvents> tile_evs(n_tiles);
                std::vector<std::vector<int>> tile_lr(n_tiles);
                bool phase_has_p2 = false;

                #pragma omp parallel for schedule(dynamic, 1) reduction(||:phase_has_p2)
                for (int ti = 0; ti < n_tiles; ++ti) {
                    int tx = tiles[ti].first;
                    int tz = tiles[ti].second;
                    int x0 = tx * TILE, x1 = std::min(sx, x0 + TILE);
                    int z0 = tz * TILE, z1 = std::min(sz, z0 + TILE);
                    FastRNG trng(tick_seed ^ (static_cast<uint64_t>(ti + 1 + phase * 1009) * 0xBF58476D1CE4E5B9ULL));
                    TickEvents &tev = tile_evs[ti];
                    auto &tlr = tile_lr[ti];

                    for (int y = y_start; y != y_end; y += y_step) {
                        if (c.layer_active[y] == 0) continue;
                        int x_len = x1 - x0;
                        int z_len = z1 - z0;
                        for (int xi = 0; xi < x_len; ++xi) {
                            int x = flip_x ? (x1 - 1 - xi) : (x0 + xi);
                            for (int zi = 0; zi < z_len; ++zi) {
                                int z = flip_z ? (z1 - 1 - zi) : (z0 + zi);
                                int i = c.idx(x, y, z);
                                uint8_t mat = c.grid[i];
                                if (mat == E_EMPTY) continue;

                                if (do_thermo && c.reactions_enabled) {
                                    if (step_phase_change(c, x, y, z, i, mat, trng, tev)) continue;
                                    mat = c.grid[i];
                                    if (mat == E_EMPTY) continue;
                                }

                                if (mat == E_FIRE || mat == E_SMOKE || mat == E_SPARK ||
                                    mat == E_NEUTRON || mat == E_PHOTON || mat == E_FIREWORK || mat == E_PLASMA) {
                                    phase_has_p2 = true;
                                    continue;
                                }
                                if (c.updated[i] != 0) continue;
                                step_cell_pass1(c, x, y, z, i, mat, trng, tev, tlr);
                            }
                        }
                    }
                }
                has_pass2 = has_pass2 || phase_has_p2;
                for (int ti = 0; ti < n_tiles; ++ti) {
                    total_ev.merge(tile_evs[ti]);
                    for (int idx_lr : tile_lr[ti]) deferred_long_range.push_back(idx_lr);
                }
            }
        } else {
            for (int y = y_start; y != y_end; y += y_step) {
                if (c.layer_active[y] == 0) continue;
                for (int xi = 0; xi < sx; ++xi) {
                    int x = flip_x ? (sx - 1 - xi) : xi;
                    for (int zi = 0; zi < sz; ++zi) {
                        int z = flip_z ? (sz - 1 - zi) : zi;
                        int i = c.idx(x, y, z);
                        uint8_t mat = c.grid[i];
                        if (mat == E_EMPTY) continue;

                        if (do_thermo && c.reactions_enabled) {
                            if (step_phase_change(c, x, y, z, i, mat, main_rng, total_ev)) continue;
                            mat = c.grid[i];
                            if (mat == E_EMPTY) continue;
                        }

                        if (mat == E_FIRE || mat == E_SMOKE || mat == E_SPARK ||
                            mat == E_NEUTRON || mat == E_PHOTON || mat == E_FIREWORK || mat == E_PLASMA) {
                            has_pass2 = true;
                            continue;
                        }
                        if (c.updated[i] != 0) continue;
                        step_cell_pass1(c, x, y, z, i, mat, main_rng, total_ev, deferred_long_range);
                    }
                }
            }
        }

        // Bloques de largo alcance (GPUMP / MAGNET)
        for (int idx_lr : deferred_long_range) {
            step_long_range(c, idx_lr, main_rng, total_ev);
        }

        // 3. Pasada 2: Gases ascendentes y proyectiles (arriba hacia abajo)
        if (has_pass2) {
            for (int y = sy - 1; y >= 0; --y) {
                if (c.layer_active[y] == 0) continue;
                for (int xi = 0; xi < sx; ++xi) {
                    int x = flip_x ? (sx - 1 - xi) : xi;
                    for (int zi = 0; zi < sz; ++zi) {
                        int z = flip_z ? (sz - 1 - zi) : zi;
                        int i = c.idx(x, y, z);
                        if (c.updated[i] != 0) continue;
                        uint8_t mat = c.grid[i];
                        if (mat == E_FIRE || mat == E_SMOKE || mat == E_SPARK ||
                            mat == E_NEUTRON || mat == E_PHOTON || mat == E_FIREWORK || mat == E_PLASMA) {
                            step_cell_pass2(c, x, y, z, i, mat, main_rng, total_ev);
                        }
                    }
                }
            }
        }

        // Empaquetar resultado en Dictionary
        GDDictionary res{};
        g_api.ctor_dict(&res, nullptr);

        GDVariant rv_grid{}, rv_seed{}, rv_life{}, rv_aux{}, rv_temp{}, rv_layer{}, rv_mflags{};
        g_api.from_pba(&rv_grid, &p_grid);   g_api.dtor_pba(&p_grid);
        g_api.from_pba(&rv_seed, &p_seed);   g_api.dtor_pba(&p_seed);
        g_api.from_pba(&rv_life, &p_life);   g_api.dtor_pba(&p_life);
        g_api.from_pba(&rv_aux, &p_aux);     g_api.dtor_pba(&p_aux);
        g_api.from_pf32(&rv_temp, &p_temp);  g_api.dtor_pf32(&p_temp);
        g_api.from_pba(&rv_layer, &p_layer); g_api.dtor_pba(&p_layer);
        if (has_mflags) {
            g_api.from_pba(&rv_mflags, &p_mflags); g_api.dtor_pba(&p_mflags);
        } else {
            rv_mflags = make_pba_from_data(fallback_mflags.data(), fallback_mflags.size());
        }

        dict_set_move(res, "grid", rv_grid);
        dict_set_move(res, "color_seed", rv_seed);
        dict_set_move(res, "life", rv_life);
        dict_set_move(res, "aux_data", rv_aux);
        dict_set_move(res, "temp", rv_temp);
        dict_set_move(res, "layer_active", rv_layer);
        dict_set_move(res, "matter_flags", rv_mflags);

        GDVariant v_dirty = make_bool_variant(total_ev.dirty); dict_set_move(res, "dirty", v_dirty);
        GDVariant v_sfx = make_int_variant(total_ev.sfx_mask); dict_set_move(res, "sfx_mask", v_sfx);
        GDVariant v_notes = make_int_variant(total_ev.notes_mask); dict_set_move(res, "notes_mask", v_notes);
        float final_exp_i = std::max(exp_intensity, total_ev.exp_intensity);
        GDVariant v_ei = make_float_variant(final_exp_i); dict_set_move(res, "explosion_intensity", v_ei);

        GDVariant rv_stomach = make_pi32_from_data(stomach_buf, 256);
        dict_set_move(res, "bh_stomach", rv_stomach);
        GDVariant rv_disc = make_pi32_from_data(total_ev.discovered_z.data(), total_ev.discovered_z.size());
        dict_set_move(res, "discovered_z", rv_disc);

        GDVariant vm1 = make_int_variant(total_ev.m_cryo); dict_set_move(res, "m_cryo", vm1);
        GDVariant vm2 = make_int_variant(total_ev.m_glass); dict_set_move(res, "m_glass", vm2);
        GDVariant vm3 = make_int_variant(total_ev.m_electric_boom); dict_set_move(res, "m_electric_boom", vm3);
        GDVariant vm4 = make_int_variant(total_ev.m_night_leds); dict_set_move(res, "m_night_leds", vm4);
        GDVariant vm5 = make_int_variant(total_ev.m_nuclear); dict_set_move(res, "m_nuclear", vm5);
        GDVariant vm6 = make_int_variant(total_ev.m_laser); dict_set_move(res, "m_laser", vm6);
        GDVariant vm7 = make_int_variant(total_ev.m_gravity); dict_set_move(res, "m_gravity", vm7);
        GDVariant vm8 = make_int_variant(total_ev.m_magnet); dict_set_move(res, "m_magnet", vm8);
        GDVariant vm9 = make_int_variant(total_ev.m_antimatter); dict_set_move(res, "m_antimatter", vm9);
        GDVariant vm10 = make_int_variant(total_ev.m_star); dict_set_move(res, "m_star", vm10);
        GDVariant vm11 = make_int_variant(total_ev.m_tokamak); dict_set_move(res, "m_tokamak", vm11);
        GDVariant vcm = make_int_variant(total_ev.codex_mask); dict_set_move(res, "codex_mask", vcm);

        std::vector<int32_t> flat_exps;
        flat_exps.reserve(total_ev.exps.size() * 4);
        for (const auto &e : total_ev.exps) {
            flat_exps.push_back(e.x); flat_exps.push_back(e.y); flat_exps.push_back(e.z); flat_exps.push_back(e.r);
        }
        GDVariant rv_exps = make_pi32_from_data(flat_exps.data(), flat_exps.size());
        dict_set_move(res, "pending_explosions", rv_exps);

        GDVariant out{};
        g_api.from_dict(&out, &res);
        g_api.dtor_dict(&res);
        return out;
    }

    // ------------------------------------------------------------------------
    // Método 2: build_render_buffers(params: Dictionary) -> Dictionary
    // Paralelo por capas Y en OpenMP + Face/Occlusion culling 6-vecinos
    // Genera directamente los 3 buffers MultiMesh (16 floats por instancia)
    // ------------------------------------------------------------------------
    static inline void push_instance(std::vector<float> &buf, float px, float py, float pz, const RGBA &col) {
        size_t o = buf.size();
        buf.resize(o + 16);
        float *p = buf.data() + o;
        p[0] = 1.0f; p[1] = 0.0f; p[2] = 0.0f; p[3] = px;
        p[4] = 0.0f; p[5] = 1.0f; p[6] = 0.0f; p[7] = py;
        p[8] = 0.0f; p[9] = 0.0f; p[10] = 1.0f; p[11] = pz;
        p[12] = col.r; p[13] = col.g; p[14] = col.b; p[15] = col.a;
    }

    static inline int bucket_cap(int count, int cur_cap) {
        if (count <= 0) return std::max(cur_cap, 0);
        if (count <= cur_cap && (cur_cap <= 4096 || count >= cur_cap / 3)) return cur_cap;
        int cap = 1024;
        while (cap < count) cap = (cap < 16384) ? (cap * 2) : (cap + 8192);
        return cap;
    }

    GDVariant build_render_buffers(const GDDictionary &params) {
        sync_custom_luts(params);
        int sx = static_cast<int>(dict_get_int(params, "size_x", 32));
        int sy = static_cast<int>(dict_get_int(params, "size_y", 32));
        int sz = static_cast<int>(dict_get_int(params, "size_z", 32));
        int slice_y = static_cast<int>(dict_get_int(params, "slice_y", sy));
        bool thermal_view = dict_get_bool(params, "thermal_view", false);
        bool do_cull = dict_get_bool(params, "cull_occluded", true);
        int cur_op_cap = static_cast<int>(dict_get_int(params, "opaque_cap", 0));
        int cur_em_cap = static_cast<int>(dict_get_int(params, "emissive_cap", 0));
        int cur_gl_cap = static_cast<int>(dict_get_int(params, "glass_cap", 0));

        GDVariant v_grid{}, v_seed{}, v_aux{}, v_temp{}, v_mflags{};
        dict_get_variant(params, "grid", v_grid);
        dict_get_variant(params, "color_seed", v_seed);
        dict_get_variant(params, "aux_data", v_aux);
        dict_get_variant(params, "temp", v_temp);
        bool has_mflags = dict_get_variant(params, "matter_flags", v_mflags) &&
                          g_api.variant_get_type(&v_mflags) == GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY &&
                          variant_packed_size(v_mflags) >= (sx * sy * sz);

        GDPacked p_grid{}, p_seed{}, p_aux{}, p_temp{}, p_mflags{};
        g_api.to_pba(&p_grid, &v_grid); g_api.variant_destroy(&v_grid);
        g_api.to_pba(&p_seed, &v_seed); g_api.variant_destroy(&v_seed);
        g_api.to_pba(&p_aux, &v_aux);   g_api.variant_destroy(&v_aux);
        g_api.to_pf32(&p_temp, &v_temp); g_api.variant_destroy(&v_temp);
        const uint8_t *mflags = nullptr;
        if (has_mflags) {
            g_api.to_pba(&p_mflags, &v_mflags);
            g_api.variant_destroy(&v_mflags);
            mflags = g_api.pba_index_const(&p_mflags, 0);
        } else if (g_api.variant_get_type(&v_mflags) != GDEXTENSION_VARIANT_TYPE_NIL) {
            g_api.variant_destroy(&v_mflags);
        }

        const uint8_t *grid = g_api.pba_index_const(&p_grid, 0);
        const uint8_t *seed = g_api.pba_index_const(&p_seed, 0);
        const uint8_t *aux  = g_api.pba_index_const(&p_aux, 0);
        const float   *temp = g_api.pf32_index_const(&p_temp, 0);

        int stride_y = sx * sz;
        int sx_m1 = sx - 1;
        int sz_m1 = sz - 1;
        int vis_y_m1 = std::min(slice_y, sy) - 1;

        std::vector<uint8_t> layer_active(sy, 0);
        std::vector<std::vector<float>> slice_op(sy), slice_em(sy), slice_gl(sy);
        std::vector<int> slice_vox(sy, 0);
        std::vector<float> slice_gpx(sy, 0), slice_gpy(sy, 0), slice_gpz(sy, 0);
        std::vector<float> slice_gcr(sy, 0), slice_gcg(sy, 0), slice_gcb(sy, 0);
        std::vector<int> slice_gs(sy, 0);

        #pragma omp parallel for schedule(dynamic, 2) if(sx * sy * sz >= 49152)
        for (int y = 0; y < sy; ++y) {
            float py = float(y) + 0.5f;
            bool visible_y = (y < slice_y);
            bool interior_y = do_cull && y > 0 && y < vis_y_m1;
            int y_base = y * stride_y;
            int vox = 0;
            auto &op = slice_op[y];
            auto &em = slice_em[y];
            auto &gl = slice_gl[y];
            float gpx = 0, gpy = 0, gpz = 0, gcr = 0, gcg = 0, gcb = 0;
            int gs = 0;

            for (int z = 0; z < sz; ++z) {
                float pz = float(z) + 0.5f;
                bool interior_yz = interior_y && z > 0 && z < sz_m1;
                int row_base = y_base + z * sx;
                for (int x = 0; x < sx; ++x) {
                    int idx = row_base + x;
                    uint8_t mat = grid[idx];
                    if (mat == E_EMPTY) continue;
                    vox += 1;
                    if (!visible_y) continue;

                    if (interior_yz && x > 0 && x < sx_m1 && mat != E_GLASS) {
                        uint8_t n1 = grid[idx - 1];
                        if (n1 != E_EMPTY && n1 != E_GLASS) {
                            uint8_t n2 = grid[idx + 1];
                            if (n2 != E_EMPTY && n2 != E_GLASS) {
                                uint8_t n3 = grid[idx - sx];
                                if (n3 != E_EMPTY && n3 != E_GLASS) {
                                    uint8_t n4 = grid[idx + sx];
                                    if (n4 != E_EMPTY && n4 != E_GLASS) {
                                        uint8_t n5 = grid[idx - stride_y];
                                        if (n5 != E_EMPTY && n5 != E_GLASS) {
                                            uint8_t n6 = grid[idx + stride_y];
                                            if (n6 != E_EMPTY && n6 != E_GLASS) {
                                                continue;
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    float px = float(x) + 0.5f;
                    if (thermal_view) {
                        RGBA col = get_thermal_color(temp[idx]);
                        push_instance(em, px, py, pz, col);
                    } else {
                        uint8_t av = aux[idx];
                        float tv = temp[idx];
                        bool is_anti = (mflags != nullptr && mflags[idx] != 0);
                        RGBA col = get_voxel_color(mat, seed[idx], av, tv, is_anti);
                        if (g_lut.translucent[mat]) {
                            push_instance(gl, px, py, pz, col);
                        } else if (is_emissive_cell(mat, av, tv, is_anti)) {
                            push_instance(em, px, py, pz, col);
                            if (mat != E_VOID) {
                                gpx += px; gpy += py; gpz += pz;
                                gcr += col.r; gcg += col.g; gcb += col.b;
                                gs += 1;
                            }
                        } else {
                            push_instance(op, px, py, pz, col);
                        }
                    }
                }
            }
            layer_active[y] = (vox > 0) ? 1 : 0;
            slice_vox[y] = vox;
            slice_gpx[y] = gpx; slice_gpy[y] = gpy; slice_gpz[y] = gpz;
            slice_gcr[y] = gcr; slice_gcg[y] = gcg; slice_gcb[y] = gcb;
            slice_gs[y] = gs;
        }

        g_api.dtor_pba(&p_grid);
        g_api.dtor_pba(&p_seed);
        g_api.dtor_pba(&p_aux);
        g_api.dtor_pf32(&p_temp);
        if (has_mflags) g_api.dtor_pba(&p_mflags);

        // Reducir contadores y fusionar buffers
        int total_voxels = 0, op_floats = 0, em_floats = 0, gl_floats = 0, glow_samples = 0;
        float gpx = 0, gpy = 0, gpz = 0, gcr = 0, gcg = 0, gcb = 0;
        for (int y = 0; y < sy; ++y) {
            total_voxels += slice_vox[y];
            op_floats += static_cast<int>(slice_op[y].size());
            em_floats += static_cast<int>(slice_em[y].size());
            gl_floats += static_cast<int>(slice_gl[y].size());
            gpx += slice_gpx[y]; gpy += slice_gpy[y]; gpz += slice_gpz[y];
            gcr += slice_gcr[y]; gcg += slice_gcg[y]; gcb += slice_gcb[y];
            glow_samples += slice_gs[y];
        }

        int op_count = op_floats / 16;
        int em_count = em_floats / 16;
        int gl_count = gl_floats / 16;

        int op_cap = bucket_cap(op_count, cur_op_cap);
        int em_cap = bucket_cap(em_count, cur_em_cap);
        int gl_cap = bucket_cap(gl_count, cur_gl_cap);

        auto pack_mm_buf = [](const std::vector<std::vector<float>> &slices, int count, int cap) -> GDVariant {
            if (count <= 0) return make_pf32_from_data(nullptr, 0);
            int total_f = cap * 16;
            GDPacked arr{};
            g_api.ctor_pf32(&arr, nullptr);
            GDVariant v{};
            g_api.from_pf32(&v, &arr);
            g_api.dtor_pf32(&arr);
            variant_packed_resize(v, total_f);
            GDPacked w{};
            g_api.to_pf32(&w, &v);
            g_api.variant_destroy(&v);
            float *dst = g_api.pf32_index(&w, 0);
            size_t off = 0;
            for (const auto &s : slices) {
                if (!s.empty()) {
                    std::memcpy(dst + off, s.data(), s.size() * sizeof(float));
                    off += s.size();
                }
            }
            if (off < static_cast<size_t>(total_f)) {
                std::memset(dst + off, 0, (static_cast<size_t>(total_f) - off) * sizeof(float));
            }
            g_api.from_pf32(&v, &w);
            g_api.dtor_pf32(&w);
            return v;
        };

        GDDictionary res{};
        g_api.ctor_dict(&res, nullptr);

        GDVariant vb_op = pack_mm_buf(slice_op, op_count, op_cap); dict_set_move(res, "opaque_buf", vb_op);
        GDVariant vb_em = pack_mm_buf(slice_em, em_count, em_cap); dict_set_move(res, "emissive_buf", vb_em);
        GDVariant vb_gl = pack_mm_buf(slice_gl, gl_count, gl_cap); dict_set_move(res, "glass_buf", vb_gl);

        GDVariant v_oc = make_int_variant(op_count); dict_set_move(res, "opaque_count", v_oc);
        GDVariant v_ec = make_int_variant(em_count); dict_set_move(res, "emissive_count", v_ec);
        GDVariant v_gc = make_int_variant(gl_count); dict_set_move(res, "glass_count", v_gc);
        GDVariant v_ok = make_int_variant(op_cap);   dict_set_move(res, "opaque_cap", v_ok);
        GDVariant v_ek = make_int_variant(em_cap);   dict_set_move(res, "emissive_cap", v_ek);
        GDVariant v_gk = make_int_variant(gl_cap);   dict_set_move(res, "glass_cap", v_gk);
        GDVariant v_tv = make_int_variant(total_voxels); dict_set_move(res, "total_voxels", v_tv);

        GDVariant v_la = make_pba_from_data(layer_active.data(), layer_active.size());
        dict_set_move(res, "layer_active", v_la);

        GDVariant v_gp = make_vec3_variant(gpx, gpy, gpz); dict_set_move(res, "glow_pos_sum", v_gp);
        GDVariant v_gc_v = make_vec3_variant(gcr, gcg, gcb); dict_set_move(res, "glow_col_sum", v_gc_v);
        GDVariant v_gs = make_int_variant(glow_samples); dict_set_move(res, "glow_samples", v_gs);

        GDVariant out{};
        g_api.from_dict(&out, &res);
        g_api.dtor_dict(&res);
        return out;
    }

    // ------------------------------------------------------------------------
    // Método 3: get_info() -> Dictionary
    // ------------------------------------------------------------------------
    GDVariant get_info() {
        GDDictionary res{};
        g_api.ctor_dict(&res, nullptr);
        GDVariant vt = make_int_variant(omp_get_max_threads()); dict_set_move(res, "threads", vt);
        GDVariant vv = make_str_variant("powder_native C++20+OpenMP v1.0"); dict_set_move(res, "version", vv);
        GDVariant out{};
        g_api.from_dict(&out, &res);
        g_api.dtor_dict(&res);
        return out;
    }
};

// ============================================================================
// Callbacks de registro en Godot ClassDB
// ============================================================================

static GDExtensionObjectPtr create_instance_cb(void *) {
    GDExtensionObjectPtr obj = g_api.classdb_construct_object(&g_api.sn_refcounted);
    auto *inst = new NativeVoxelAccel();
    g_api.object_set_instance(obj, &g_api.sn_class, inst);
    return obj;
}

static void free_instance_cb(void *, GDExtensionClassInstancePtr p_instance) {
    delete static_cast<NativeVoxelAccel *>(p_instance);
}

static void call_get_info(void *, GDExtensionClassInstancePtr p_instance,
                          const GDExtensionConstVariantPtr *, GDExtensionInt,
                          GDExtensionVariantPtr r_return, GDExtensionCallError *r_error) {
    auto *self = static_cast<NativeVoxelAccel *>(p_instance);
    GDVariant ret = self->get_info();
    g_api.variant_new_copy(r_return, &ret);
    g_api.variant_destroy(&ret);
    if (r_error) r_error->error = GDEXTENSION_CALL_OK;
}

static void call_step_simulation(void *, GDExtensionClassInstancePtr p_instance,
                                 const GDExtensionConstVariantPtr *p_args, GDExtensionInt p_arg_count,
                                 GDExtensionVariantPtr r_return, GDExtensionCallError *r_error) {
    if (p_arg_count < 1 || g_api.variant_get_type(p_args[0]) != GDEXTENSION_VARIANT_TYPE_DICTIONARY) {
        if (r_error) r_error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
        return;
    }
    auto *self = static_cast<NativeVoxelAccel *>(p_instance);
    GDDictionary params{};
    g_api.to_dict(&params, const_cast<GDExtensionVariantPtr>(p_args[0]));
    GDVariant ret = self->step_simulation(params);
    g_api.dtor_dict(&params);
    g_api.variant_new_copy(r_return, &ret);
    g_api.variant_destroy(&ret);
    if (r_error) r_error->error = GDEXTENSION_CALL_OK;
}

static void call_build_render_buffers(void *, GDExtensionClassInstancePtr p_instance,
                                      const GDExtensionConstVariantPtr *p_args, GDExtensionInt p_arg_count,
                                      GDExtensionVariantPtr r_return, GDExtensionCallError *r_error) {
    if (p_arg_count < 1 || g_api.variant_get_type(p_args[0]) != GDEXTENSION_VARIANT_TYPE_DICTIONARY) {
        if (r_error) r_error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
        return;
    }
    auto *self = static_cast<NativeVoxelAccel *>(p_instance);
    GDDictionary params{};
    g_api.to_dict(&params, const_cast<GDExtensionVariantPtr>(p_args[0]));
    GDVariant ret = self->build_render_buffers(params);
    g_api.dtor_dict(&params);
    g_api.variant_new_copy(r_return, &ret);
    g_api.variant_destroy(&ret);
    if (r_error) r_error->error = GDEXTENSION_CALL_OK;
}

static void register_dict_method(const char *name, GDExtensionClassMethodCall call_fn, bool has_arg) {
    GDStringName sn_name = make_sn(name);
    GDStringName sn_arg = make_sn("params");
    GDString gs_hint{};
    g_api.string_new_with_utf8_chars(&gs_hint, "");

    GDExtensionPropertyInfo ret_info{};
    ret_info.type = GDEXTENSION_VARIANT_TYPE_DICTIONARY;
    ret_info.name = &g_api.sn_empty;
    ret_info.class_name = &g_api.sn_empty;
    ret_info.hint = 0;
    ret_info.hint_string = &gs_hint;
    ret_info.usage = 6; // PROPERTY_USAGE_DEFAULT

    GDExtensionPropertyInfo arg_info{};
    arg_info.type = GDEXTENSION_VARIANT_TYPE_DICTIONARY;
    arg_info.name = &sn_arg;
    arg_info.class_name = &g_api.sn_empty;
    arg_info.hint = 0;
    arg_info.hint_string = &gs_hint;
    arg_info.usage = 6;

    GDExtensionClassMethodArgumentMetadata arg_meta = GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE;

    GDExtensionClassMethodInfo mi{};
    mi.name = &sn_name;
    mi.method_userdata = nullptr;
    mi.call_func = call_fn;
    mi.ptrcall_func = nullptr;
    mi.method_flags = GDEXTENSION_METHOD_FLAGS_DEFAULT;
    mi.has_return_value = 1;
    mi.return_value_info = &ret_info;
    mi.return_value_metadata = GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE;
    mi.argument_count = has_arg ? 1 : 0;
    mi.arguments_info = has_arg ? &arg_info : nullptr;
    mi.arguments_metadata = has_arg ? &arg_meta : nullptr;
    mi.default_argument_count = 0;
    mi.default_arguments = nullptr;

    g_api.classdb_register_extension_class_method(g_api.library, &g_api.sn_class, &mi);

    g_api.dtor_string(&gs_hint);
    free_sn(sn_arg);
    free_sn(sn_name);
}

static void initialize_module(void *, GDExtensionInitializationLevel p_level) {
    if (p_level != GDEXTENSION_INITIALIZATION_SCENE) return;

    g_api.sn_refcounted = make_sn("RefCounted");
    g_api.sn_class = make_sn("NativeVoxelAccel");
    g_api.sn_size = make_sn("size");
    g_api.sn_resize = make_sn("resize");
    g_api.sn_empty = make_sn("");

    GDExtensionClassCreationInfo3 info{};
    info.is_virtual = 0;
    info.is_abstract = 0;
    info.is_exposed = 1;
    info.is_runtime = 0;
    info.create_instance_func = create_instance_cb;
    info.free_instance_func = free_instance_cb;

    g_api.classdb_register_extension_class3(g_api.library, &g_api.sn_class, &g_api.sn_refcounted, &info);
    register_dict_method("get_info", call_get_info, false);
    register_dict_method("step_simulation", call_step_simulation, true);
    register_dict_method("build_render_buffers", call_build_render_buffers, true);
}

static void deinitialize_module(void *, GDExtensionInitializationLevel p_level) {
    if (p_level != GDEXTENSION_INITIALIZATION_SCENE) return;
    g_api.classdb_unregister_extension_class(g_api.library, &g_api.sn_class);
    free_sn(g_api.sn_empty);
    free_sn(g_api.sn_resize);
    free_sn(g_api.sn_size);
    free_sn(g_api.sn_class);
    free_sn(g_api.sn_refcounted);
}

} // namespace

extern "C" GDExtensionBool powder_native_init(
    GDExtensionInterfaceGetProcAddress p_get_proc_address,
    GDExtensionClassLibraryPtr p_library,
    GDExtensionInitialization *r_initialization
) {
    g_api.library = p_library;

    g_api.classdb_construct_object = load_fn<GDExtensionInterfaceClassdbConstructObject>(p_get_proc_address, "classdb_construct_object");
    g_api.classdb_register_extension_class3 = load_fn<GDExtensionInterfaceClassdbRegisterExtensionClass3>(p_get_proc_address, "classdb_register_extension_class3");
    g_api.classdb_register_extension_class_method = load_fn<GDExtensionInterfaceClassdbRegisterExtensionClassMethod>(p_get_proc_address, "classdb_register_extension_class_method");
    g_api.classdb_unregister_extension_class = load_fn<GDExtensionInterfaceClassdbUnregisterExtensionClass>(p_get_proc_address, "classdb_unregister_extension_class");
    g_api.object_set_instance = load_fn<GDExtensionInterfaceObjectSetInstance>(p_get_proc_address, "object_set_instance");

    g_api.string_new_with_utf8_chars = load_fn<GDExtensionInterfaceStringNewWithUtf8Chars>(p_get_proc_address, "string_new_with_utf8_chars");
    g_api.string_name_new_with_utf8_chars = load_fn<GDExtensionInterfaceStringNameNewWithUtf8Chars>(p_get_proc_address, "string_name_new_with_utf8_chars");

    g_api.variant_new_copy = load_fn<GDExtensionInterfaceVariantNewCopy>(p_get_proc_address, "variant_new_copy");
    g_api.variant_new_nil = load_fn<GDExtensionInterfaceVariantNewNil>(p_get_proc_address, "variant_new_nil");
    g_api.variant_destroy = load_fn<GDExtensionInterfaceVariantDestroy>(p_get_proc_address, "variant_destroy");
    g_api.variant_get_type = load_fn<GDExtensionInterfaceVariantGetType>(p_get_proc_address, "variant_get_type");
    g_api.variant_call = load_fn<GDExtensionInterfaceVariantCall>(p_get_proc_address, "variant_call");
    g_api.get_variant_from_type = load_fn<GDExtensionInterfaceGetVariantFromTypeConstructor>(p_get_proc_address, "get_variant_from_type_constructor");
    g_api.get_variant_to_type = load_fn<GDExtensionInterfaceGetVariantToTypeConstructor>(p_get_proc_address, "get_variant_to_type_constructor");
    g_api.get_ptr_constructor = load_fn<GDExtensionInterfaceVariantGetPtrConstructor>(p_get_proc_address, "variant_get_ptr_constructor");
    g_api.get_ptr_destructor = load_fn<GDExtensionInterfaceVariantGetPtrDestructor>(p_get_proc_address, "variant_get_ptr_destructor");

    g_api.dict_op_index = load_fn<GDExtensionInterfaceDictionaryOperatorIndex>(p_get_proc_address, "dictionary_operator_index");
    g_api.dict_op_index_const = load_fn<GDExtensionInterfaceDictionaryOperatorIndexConst>(p_get_proc_address, "dictionary_operator_index_const");

    g_api.pba_index = load_fn<GDExtensionInterfacePackedByteArrayOperatorIndex>(p_get_proc_address, "packed_byte_array_operator_index");
    g_api.pba_index_const = load_fn<GDExtensionInterfacePackedByteArrayOperatorIndexConst>(p_get_proc_address, "packed_byte_array_operator_index_const");
    g_api.pi32_index = load_fn<GDExtensionInterfacePackedInt32ArrayOperatorIndex>(p_get_proc_address, "packed_int32_array_operator_index");
    g_api.pi32_index_const = load_fn<GDExtensionInterfacePackedInt32ArrayOperatorIndexConst>(p_get_proc_address, "packed_int32_array_operator_index_const");
    g_api.pf32_index = load_fn<GDExtensionInterfacePackedFloat32ArrayOperatorIndex>(p_get_proc_address, "packed_float32_array_operator_index");
    g_api.pf32_index_const = load_fn<GDExtensionInterfacePackedFloat32ArrayOperatorIndexConst>(p_get_proc_address, "packed_float32_array_operator_index_const");

    g_api.from_bool    = g_api.get_variant_from_type(GDEXTENSION_VARIANT_TYPE_BOOL);
    g_api.from_int     = g_api.get_variant_from_type(GDEXTENSION_VARIANT_TYPE_INT);
    g_api.from_float   = g_api.get_variant_from_type(GDEXTENSION_VARIANT_TYPE_FLOAT);
    g_api.from_string  = g_api.get_variant_from_type(GDEXTENSION_VARIANT_TYPE_STRING);
    g_api.from_vector3 = g_api.get_variant_from_type(GDEXTENSION_VARIANT_TYPE_VECTOR3);
    g_api.from_dict    = g_api.get_variant_from_type(GDEXTENSION_VARIANT_TYPE_DICTIONARY);
    g_api.from_pba     = g_api.get_variant_from_type(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY);
    g_api.from_pi32    = g_api.get_variant_from_type(GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY);
    g_api.from_pf32    = g_api.get_variant_from_type(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY);

    g_api.to_bool  = g_api.get_variant_to_type(GDEXTENSION_VARIANT_TYPE_BOOL);
    g_api.to_int   = g_api.get_variant_to_type(GDEXTENSION_VARIANT_TYPE_INT);
    g_api.to_float = g_api.get_variant_to_type(GDEXTENSION_VARIANT_TYPE_FLOAT);
    g_api.to_dict  = g_api.get_variant_to_type(GDEXTENSION_VARIANT_TYPE_DICTIONARY);
    g_api.to_pba   = g_api.get_variant_to_type(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY);
    g_api.to_pi32  = g_api.get_variant_to_type(GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY);
    g_api.to_pf32  = g_api.get_variant_to_type(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY);

    g_api.ctor_dict = g_api.get_ptr_constructor(GDEXTENSION_VARIANT_TYPE_DICTIONARY, 0);
    g_api.ctor_pba  = g_api.get_ptr_constructor(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY, 0);
    g_api.ctor_pi32 = g_api.get_ptr_constructor(GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY, 0);
    g_api.ctor_pf32 = g_api.get_ptr_constructor(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY, 0);

    g_api.dtor_string      = g_api.get_ptr_destructor(GDEXTENSION_VARIANT_TYPE_STRING);
    g_api.dtor_string_name = g_api.get_ptr_destructor(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
    g_api.dtor_dict        = g_api.get_ptr_destructor(GDEXTENSION_VARIANT_TYPE_DICTIONARY);
    g_api.dtor_pba         = g_api.get_ptr_destructor(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY);
    g_api.dtor_pi32        = g_api.get_ptr_destructor(GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY);
    g_api.dtor_pf32        = g_api.get_ptr_destructor(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY);

    r_initialization->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
    r_initialization->userdata = nullptr;
    r_initialization->initialize = initialize_module;
    r_initialization->deinitialize = deinitialize_module;
    return 1;
}
