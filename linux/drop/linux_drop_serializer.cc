#include "drop/linux_drop_serializer.h"

#include <glib/gstdio.h>

FlValue* linux_serialize_local_path(const gchar* path, int depth) {
  gboolean is_dir = g_file_test(path, G_FILE_TEST_IS_DIR);
  gint64 size = 0;
  g_autoptr(FlValue) children = fl_value_new_list();

  if (is_dir && depth < 3) {
    GDir* dir = g_dir_open(path, 0, nullptr);
    if (dir != nullptr) {
      const gchar* entry_name = nullptr;
      while ((entry_name = g_dir_read_name(dir)) != nullptr) {
        if (entry_name[0] == '.') continue;
        g_autofree gchar* child_path = g_build_filename(path, entry_name, nullptr);
        FlValue* child_val = linux_serialize_local_path(child_path, depth + 1);
        FlValue* child_size = fl_value_lookup_string(child_val, "size");
        if (child_size != nullptr && fl_value_get_type(child_size) == FL_VALUE_TYPE_INT) {
          size += fl_value_get_int(child_size);
        }
        fl_value_append_take(children, child_val);
      }
      g_dir_close(dir);
    }
  } else if (!is_dir) {
    GStatBuf st;
    if (g_stat(path, &st) == 0) {
      size = static_cast<gint64>(st.st_size);
    }
  }

  g_autofree gchar* basename = g_path_get_basename(path);
  g_autofree gchar* uri = g_filename_to_uri(path, nullptr, nullptr);

  FlValue* map = fl_value_new_map();
  fl_value_set_string_take(map, "name", fl_value_new_string(basename ? basename : path));
  fl_value_set_string_take(map, "path", fl_value_new_string(path));
  fl_value_set_string_take(map, "uri", fl_value_new_string(uri ? uri : ""));
  fl_value_set_string_take(map, "isDirectory", fl_value_new_bool(is_dir));
  fl_value_set_string_take(map, "size", fl_value_new_int(size));
  fl_value_set_string(map, "children", children);
  return map;
}
