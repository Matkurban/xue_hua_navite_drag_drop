#include "drop/linux_drop_handler.h"

#include "dragout/linux_drag_out_handler.h"
#include "drop/linux_drop_serializer.h"

static gboolean on_gtk_drag_motion(GtkWidget* /*widget*/, GdkDragContext* context,
                                   gint x, gint y, guint time, gpointer user_data) {
  XueHuaNaviteDragDropPlugin* self = XUE_HUA_NAVITE_DRAG_DROP_PLUGIN(user_data);
  g_autoptr(FlValue) args = fl_value_new_map();
  fl_value_set_string_take(args, "x", fl_value_new_float(static_cast<double>(x)));
  fl_value_set_string_take(args, "y", fl_value_new_float(static_cast<double>(y)));
  fl_method_channel_invoke_method(self->channel, "onDragUpdated", args, nullptr, nullptr, nullptr);
  gdk_drag_status(context, self->current_action, time);
  return TRUE;
}

static void on_gtk_drag_leave(GtkWidget* /*widget*/, GdkDragContext* /*context*/,
                              guint /*time*/, gpointer user_data) {
  XueHuaNaviteDragDropPlugin* self = XUE_HUA_NAVITE_DRAG_DROP_PLUGIN(user_data);
  fl_method_channel_invoke_method(self->channel, "onDragExited", nullptr, nullptr, nullptr, nullptr);
}

static void on_gtk_drag_data_received(GtkWidget* /*widget*/, GdkDragContext* context,
                                      gint x, gint y, GtkSelectionData* data,
                                      guint /*info*/, guint time, gpointer user_data) {
  XueHuaNaviteDragDropPlugin* self = XUE_HUA_NAVITE_DRAG_DROP_PLUGIN(user_data);
  if (self->current_action == static_cast<GdkDragAction>(0)) {
    gtk_drag_finish(context, FALSE, FALSE, time);
    return;
  }

  gchar** uris = gtk_selection_data_get_uris(data);
  g_autoptr(FlValue) items = fl_value_new_list();

  if (uris != nullptr) {
    for (int i = 0; uris[i] != nullptr; ++i) {
      g_autofree gchar* local_path = g_filename_from_uri(uris[i], nullptr, nullptr);
      if (local_path != nullptr) {
        fl_value_append_take(items, linux_serialize_local_path(local_path, 0));
      }
    }
    g_strfreev(uris);
  }

  g_autoptr(FlValue) payload = fl_value_new_map();
  fl_value_set_string_take(payload, "x", fl_value_new_float(static_cast<double>(x)));
  fl_value_set_string_take(payload, "y", fl_value_new_float(static_cast<double>(y)));
  fl_value_set_string(payload, "items", items);

  fl_method_channel_invoke_method(self->channel, "onPerformDrop", payload, nullptr, nullptr, nullptr);
  gtk_drag_finish(context, TRUE, FALSE, time);
}

void linux_ensure_drop_target_registered(XueHuaNaviteDragDropPlugin* self) {
  if (self->drop_registered && self->attached_widget != nullptr) {
    return;
  }
  if (self->registrar == nullptr) {
    return;
  }
  FlView* fl_view = fl_plugin_registrar_get_view(self->registrar);
  if (fl_view == nullptr) {
    return;
  }
  GtkWidget* widget = GTK_WIDGET(fl_view);
  GtkTargetEntry targets[] = {
      {const_cast<gchar*>("text/uri-list"), 0, 0},
  };
  gtk_drag_dest_set(
      widget, GTK_DEST_DEFAULT_ALL, targets, 1,
      static_cast<GdkDragAction>(GDK_ACTION_COPY | GDK_ACTION_MOVE | GDK_ACTION_LINK));

  self->attached_widget = widget;
  g_object_add_weak_pointer(G_OBJECT(widget),
                            reinterpret_cast<gpointer*>(&self->attached_widget));

  self->drag_motion_handler_id = g_signal_connect(
      widget, "drag-motion", G_CALLBACK(on_gtk_drag_motion), self);
  self->drag_leave_handler_id = g_signal_connect(
      widget, "drag-leave", G_CALLBACK(on_gtk_drag_leave), self);
  self->drag_data_received_handler_id = g_signal_connect(
      widget, "drag-data-received", G_CALLBACK(on_gtk_drag_data_received), self);
  self->drag_data_get_handler_id = g_signal_connect(
      widget, "drag-data-get", G_CALLBACK(linux_on_gtk_drag_data_get), self);
  self->drag_end_handler_id = g_signal_connect(
      widget, "drag-end", G_CALLBACK(linux_on_gtk_drag_end), self);

  self->drop_registered = TRUE;
}

void linux_detach_drop_target(XueHuaNaviteDragDropPlugin* self) {
  if (self->attached_widget != nullptr) {
    GtkWidget* widget = self->attached_widget;
    if (self->drag_motion_handler_id != 0) {
      g_signal_handler_disconnect(widget, self->drag_motion_handler_id);
      self->drag_motion_handler_id = 0;
    }
    if (self->drag_leave_handler_id != 0) {
      g_signal_handler_disconnect(widget, self->drag_leave_handler_id);
      self->drag_leave_handler_id = 0;
    }
    if (self->drag_data_received_handler_id != 0) {
      g_signal_handler_disconnect(widget, self->drag_data_received_handler_id);
      self->drag_data_received_handler_id = 0;
    }
    if (self->drag_data_get_handler_id != 0) {
      g_signal_handler_disconnect(widget, self->drag_data_get_handler_id);
      self->drag_data_get_handler_id = 0;
    }
    if (self->drag_end_handler_id != 0) {
      g_signal_handler_disconnect(widget, self->drag_end_handler_id);
      self->drag_end_handler_id = 0;
    }
    g_object_remove_weak_pointer(G_OBJECT(widget),
                                 reinterpret_cast<gpointer*>(&self->attached_widget));
    self->attached_widget = nullptr;
  }
  self->drop_registered = FALSE;
}
