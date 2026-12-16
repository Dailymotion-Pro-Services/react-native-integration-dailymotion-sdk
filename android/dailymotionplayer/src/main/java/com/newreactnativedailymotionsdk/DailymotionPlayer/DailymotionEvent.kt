package com.newreactnativedailymotionsdk.DailymotionPlayer

import com.facebook.react.bridge.WritableMap
import com.facebook.react.uimanager.events.Event

class DailymotionEvent(
    surfaceId: Int,
    viewId: Int,
    private val eventData: WritableMap
) : Event<DailymotionEvent>(surfaceId, viewId) {

    companion object {
        const val EVENT_NAME = "onEvent"
    }

    override fun getEventName(): String = EVENT_NAME

    // Events can be emitted many times per second (e.g. progress) and must not be coalesced away.
    override fun canCoalesce(): Boolean = false

    override fun getEventData(): WritableMap = eventData
}
