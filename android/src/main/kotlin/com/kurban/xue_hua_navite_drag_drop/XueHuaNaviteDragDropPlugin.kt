package com.kurban.xue_hua_navite_drag_drop

import android.app.Activity
import com.kurban.xue_hua_navite_drag_drop.dragout.DragOutCoordinator
import com.kurban.xue_hua_navite_drag_drop.drop.DropEventHandler
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

/** XueHuaNaviteDragDropPlugin */
class XueHuaNaviteDragDropPlugin :
    FlutterPlugin,
    MethodCallHandler,
    ActivityAware {

    private var channel: MethodChannel? = null
    private var activity: Activity? = null
    private var dropEventHandler: DropEventHandler? = null
    private var dragOutCoordinator: DragOutCoordinator? = null
    private var allowDrop: Boolean = true

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        val methodChannel = MethodChannel(
            flutterPluginBinding.binaryMessenger,
            "xue_hua_navite_drag_drop"
        )
        channel = methodChannel
        val coordinator = DragOutCoordinator(methodChannel)
        val handler = DropEventHandler(methodChannel) {
            coordinator.consumeActiveDragOut()
        }
        handler.setAllowDrop(allowDrop)
        dragOutCoordinator = coordinator
        dropEventHandler = handler
        methodChannel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "initDragDrop" -> {
                activity?.let { dropEventHandler?.attach(it) }
                result.success(null)
            }
            "setDropEffect" -> {
                val op = call.argument<String>("operation") ?: "copy"
                allowDrop = op != "none"
                dropEventHandler?.setAllowDrop(allowDrop)
                result.success(null)
            }
            "startDragOut" -> {
                activity?.let { dropEventHandler?.attach(it) }
                val items = call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
                if (items.isEmpty()) {
                    result.success(false)
                    return
                }
                val touchX = call.argument<Double>("x") ?: 0.0
                val touchY = call.argument<Double>("y") ?: 0.0
                val coordinator = dragOutCoordinator
                if (coordinator == null) {
                    result.success(false)
                    return
                }
                coordinator.startDragOut(activity, items, touchX, touchY, result)
            }
            else -> result.notImplemented()
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        dropEventHandler?.dispose()
        dropEventHandler = null
        dragOutCoordinator = null
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        dropEventHandler?.attach(binding.activity)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        dropEventHandler?.detach()
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        dropEventHandler?.attach(binding.activity)
    }

    override fun onDetachedFromActivity() {
        dropEventHandler?.detach()
        activity = null
    }
}
