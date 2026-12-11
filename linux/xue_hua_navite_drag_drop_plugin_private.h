#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_PLUGIN_PRIVATE_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_PLUGIN_PRIVATE_H_

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

#include "include/xue_hua_navite_drag_drop/xue_hua_navite_drag_drop_plugin.h"

#define XUE_HUA_NAVITE_DRAG_DROP_PLUGIN(obj)                                  \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), xue_hua_navite_drag_drop_plugin_get_type(), \
                              XueHuaNaviteDragDropPlugin))

struct _XueHuaNaviteDragDropPlugin {
  GObject parent_instance;
  FlPluginRegistrar* registrar;
  FlMethodChannel* channel;
  GtkWidget* attached_widget;
  gboolean drop_registered;
  GdkDragAction current_action;
  GPtrArray* drag_out_uris;
  gulong drag_motion_handler_id;
  gulong drag_leave_handler_id;
  gulong drag_data_received_handler_id;
  gulong drag_data_get_handler_id;
  gulong drag_end_handler_id;
};

// Handles method calls from Flutter on Linux.
void xue_hua_navite_drag_drop_plugin_handle_method_call(
    XueHuaNaviteDragDropPlugin* self,
    FlMethodCall* method_call);

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_PLUGIN_PRIVATE_H_
