#include "include/xue_hua_navite_drag_drop/xue_hua_navite_drag_drop_plugin.h"

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

#include <cstring>

#include "dragout/linux_drag_out_handler.h"
#include "drop/linux_drop_handler.h"
#include "xue_hua_navite_drag_drop_plugin_private.h"

G_DEFINE_TYPE(XueHuaNaviteDragDropPlugin, xue_hua_navite_drag_drop_plugin, g_object_get_type())

void xue_hua_navite_drag_drop_plugin_handle_method_call(
    XueHuaNaviteDragDropPlugin* self,
    FlMethodCall* method_call) {
  g_autoptr(FlMethodResponse) response = nullptr;
  const gchar* method = fl_method_call_get_name(method_call);
  FlValue* args = fl_method_call_get_args(method_call);

  if (strcmp(method, "initDragDrop") == 0) {
    linux_ensure_drop_target_registered(self);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (strcmp(method, "setDropEffect") == 0) {
    if (args != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_MAP) {
      FlValue* op_val = fl_value_lookup_string(args, "operation");
      if (op_val != nullptr && fl_value_get_type(op_val) == FL_VALUE_TYPE_STRING) {
        const gchar* op = fl_value_get_string(op_val);
        if (g_strcmp0(op, "none") == 0) {
          self->current_action = static_cast<GdkDragAction>(0);
        } else if (g_strcmp0(op, "move") == 0) {
          self->current_action = GDK_ACTION_MOVE;
        } else if (g_strcmp0(op, "link") == 0) {
          self->current_action = GDK_ACTION_LINK;
        } else {
          self->current_action = GDK_ACTION_COPY;
        }
      }
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (strcmp(method, "startDragOut") == 0) {
    linux_ensure_drop_target_registered(self);
    gboolean started = FALSE;
    if (linux_prepare_drag_out_uris(self, args)) {
      started = linux_begin_gtk_drag_with_uris(self);
    }
    g_autoptr(FlValue) res = fl_value_new_bool(started);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(res));
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }

  fl_method_call_respond(method_call, response, nullptr);
}

static void xue_hua_navite_drag_drop_plugin_dispose(GObject* object) {
  XueHuaNaviteDragDropPlugin* self = XUE_HUA_NAVITE_DRAG_DROP_PLUGIN(object);
  linux_detach_drop_target(self);
  if (self->drag_out_uris != nullptr) {
    g_ptr_array_free(self->drag_out_uris, TRUE);
    self->drag_out_uris = nullptr;
  }
  g_clear_object(&self->channel);
  g_clear_object(&self->registrar);
  G_OBJECT_CLASS(xue_hua_navite_drag_drop_plugin_parent_class)->dispose(object);
}

static void xue_hua_navite_drag_drop_plugin_class_init(XueHuaNaviteDragDropPluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = xue_hua_navite_drag_drop_plugin_dispose;
}

static void xue_hua_navite_drag_drop_plugin_init(XueHuaNaviteDragDropPlugin* self) {
  self->attached_widget = nullptr;
  self->drop_registered = FALSE;
  self->current_action = GDK_ACTION_COPY;
  self->drag_out_uris = nullptr;
  self->drag_motion_handler_id = 0;
  self->drag_leave_handler_id = 0;
  self->drag_data_received_handler_id = 0;
  self->drag_data_get_handler_id = 0;
  self->drag_end_handler_id = 0;
}

static void method_call_cb(FlMethodChannel* /*channel*/, FlMethodCall* method_call,
                           gpointer user_data) {
  XueHuaNaviteDragDropPlugin* plugin = XUE_HUA_NAVITE_DRAG_DROP_PLUGIN(user_data);
  xue_hua_navite_drag_drop_plugin_handle_method_call(plugin, method_call);
}

void xue_hua_navite_drag_drop_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  XueHuaNaviteDragDropPlugin* plugin = XUE_HUA_NAVITE_DRAG_DROP_PLUGIN(
      g_object_new(xue_hua_navite_drag_drop_plugin_get_type(), nullptr));

  plugin->registrar = FL_PLUGIN_REGISTRAR(g_object_ref(registrar));

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  plugin->channel =
      fl_method_channel_new(fl_plugin_registrar_get_messenger(registrar),
                            "xue_hua_navite_drag_drop",
                            FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(plugin->channel, method_call_cb,
                                            g_object_ref(plugin),
                                            g_object_unref);

  g_object_unref(plugin);
}
