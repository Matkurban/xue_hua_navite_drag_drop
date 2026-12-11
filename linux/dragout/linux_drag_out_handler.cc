#include "dragout/linux_drag_out_handler.h"

#include <cstring>

void linux_on_gtk_drag_data_get(GtkWidget* /*widget*/, GdkDragContext* /*context*/,
                                GtkSelectionData* selection_data, guint /*info*/,
                                guint /*time*/, gpointer user_data) {
  XueHuaNaviteDragDropPlugin* self = XUE_HUA_NAVITE_DRAG_DROP_PLUGIN(user_data);
  if (self->drag_out_uris != nullptr && self->drag_out_uris->len > 0) {
    gtk_selection_data_set_uris(selection_data,
                                reinterpret_cast<gchar**>(self->drag_out_uris->pdata));
  }
}

void linux_on_gtk_drag_end(GtkWidget* /*widget*/, GdkDragContext* context,
                           gpointer user_data) {
  XueHuaNaviteDragDropPlugin* self = XUE_HUA_NAVITE_DRAG_DROP_PLUGIN(user_data);
  const GdkDragAction selected = gdk_drag_context_get_selected_action(context);
  const gboolean success = selected != static_cast<GdkDragAction>(0);
  g_autoptr(FlValue) payload = fl_value_new_map();
  fl_value_set_string_take(payload, "success", fl_value_new_bool(success));
  fl_method_channel_invoke_method(self->channel, "onDragOutEnded", payload, nullptr, nullptr, nullptr);
}

gboolean linux_prepare_drag_out_uris(XueHuaNaviteDragDropPlugin* self,
                                     FlValue* args) {
  if (self->drag_out_uris != nullptr) {
    g_ptr_array_free(self->drag_out_uris, TRUE);
  }
  self->drag_out_uris = g_ptr_array_new_with_free_func(g_free);

  if (args != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_MAP) {
    FlValue* items = fl_value_lookup_string(args, "items");
    if (items != nullptr && fl_value_get_type(items) == FL_VALUE_TYPE_LIST) {
      size_t len = fl_value_get_length(items);
      for (size_t i = 0; i < len; ++i) {
        FlValue* item = fl_value_get_list_value(items, i);
        FlValue* path_val = fl_value_lookup_string(item, "filePath");
        if (path_val != nullptr && fl_value_get_type(path_val) == FL_VALUE_TYPE_STRING) {
          const gchar* path_str = fl_value_get_string(path_val);
          if (path_str != nullptr && strlen(path_str) > 0 &&
              g_file_test(path_str, G_FILE_TEST_EXISTS)) {
            gchar* uri = g_filename_to_uri(path_str, nullptr, nullptr);
            if (uri != nullptr) {
              g_ptr_array_add(self->drag_out_uris, uri);
            }
          }
        }
      }
    }
  }
  g_ptr_array_add(self->drag_out_uris, nullptr);
  return self->drag_out_uris->len > 1 ? TRUE : FALSE;
}

gboolean linux_begin_gtk_drag_with_uris(XueHuaNaviteDragDropPlugin* self) {
  if (self->registrar == nullptr) {
    return FALSE;
  }
  FlView* fl_view = fl_plugin_registrar_get_view(self->registrar);
  if (fl_view == nullptr) {
    return FALSE;
  }
  GtkWidget* widget = GTK_WIDGET(fl_view);

  GtkTargetEntry targets[] = {
      {const_cast<gchar*>("text/uri-list"), 0, 0},
  };
  GtkTargetList* target_list = gtk_target_list_new(targets, 1);
  GdkEvent* current_event = gtk_get_current_event();
  GdkDragContext* ctx = gtk_drag_begin_with_coordinates(
      widget, target_list,
      static_cast<GdkDragAction>(GDK_ACTION_COPY | GDK_ACTION_MOVE),
      1, current_event, -1, -1);
  if (current_event != nullptr) {
    gdk_event_free(current_event);
  }
  gtk_target_list_unref(target_list);
  return ctx != nullptr ? TRUE : FALSE;
}
