#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_LINUX_DRAG_OUT_HANDLER_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_LINUX_DRAG_OUT_HANDLER_H_

#include "xue_hua_navite_drag_drop_plugin_private.h"

void linux_on_gtk_drag_data_get(GtkWidget* widget, GdkDragContext* context,
                                GtkSelectionData* selection_data, guint info,
                                guint time, gpointer user_data);

void linux_on_gtk_drag_end(GtkWidget* widget, GdkDragContext* context,
                           gpointer user_data);

gboolean linux_prepare_drag_out_uris(XueHuaNaviteDragDropPlugin* self,
                                     FlValue* args);

gboolean linux_begin_gtk_drag_with_uris(XueHuaNaviteDragDropPlugin* self);

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_DRAG_DROP_LINUX_DRAG_OUT_HANDLER_H_
