trigger CTINotificationTrigger on CTI_Notification__e (after insert) {
    PlatformEventHandler.handleEvents(Trigger.new);
}