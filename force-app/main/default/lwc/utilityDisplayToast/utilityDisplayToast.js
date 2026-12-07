import { ShowToastEvent } from 'lightning/platformShowToastEvent';
/* displayToast - Import this method for any Toast event
title: -Toast title
message: Success or Error Message,
messageData: URL or SalesforceId,
variant: Sucess/error/info/warning,
mode: dismissible /pester/sticky*/
export function displayToast(title, message, messageData, variant, mode) {
    mode == (null || '' || undefined) ?
        'dismissible' : mode;
    dispatchEvent(
        new ShowToastEvent({
            title: title,
            message: message,
            messageData: messageData,
            variant: variant,
            mode: mode
        })
    )
}