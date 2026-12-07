/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : CaseAutoCloseEmailScheduler
 * Author          : pruthvi
 * Created Date    : Jan 30, 2026
 * Last Modified By: Pruthvi
 * Last Modified On: Jan 30, 2026
 * Description     : This class implements scheduling the CaseAutoCloseEmailBatch.
 *  Bitrix-23950
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Jan 30, 2026  │ pruthvi  │ Initial version
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */

global class CaseAutoCloseEmailScheduler implements Schedulable {

    global void execute(SchedulableContext sc) {
        Database.executeBatch(new CaseAutoCloseEmailBatch(), 200);
    }
}