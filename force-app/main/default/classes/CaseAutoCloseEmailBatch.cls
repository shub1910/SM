/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : CaseAutoCloseEmailBatch
 * Author          : pruthvi
 * Created Date    : Jan 30, 2026
 * Last Modified By: pruthvi
 * Last Modified On: Jan 30, 2026
 * Description     : this batch runs to close the completed email-to-cases which status is completed and older than 7 days.
 *  Bitrix-23950
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Jan 30, 2026  │ pruthvi  │ Initial version
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */

global class CaseAutoCloseEmailBatch implements Database.Batchable<SObject> {

    global Database.QueryLocator start(Database.BatchableContext bc) {

        return Database.getQueryLocator(
            'SELECT Id, Status ' +
            'FROM Case ' +
            'WHERE Status = \'Completed\' ' +
            'AND RecordType.DeveloperName IN (\'CRM_Email\', \'Collections_Email\')'
        );
    }

    global void execute(Database.BatchableContext bc, List<Case> scope) {

        Set<Id> caseIds = new Set<Id>();
        for (Case c : scope) {
            caseIds.add(c.Id);
        }

        Map<Id, DateTime> lastInboundMap = new Map<Id, DateTime>();

        for (AggregateResult ar : [
            SELECT ParentId, MAX(MessageDate) maxDate
            FROM EmailMessage
            WHERE Incoming = true
            AND ParentId IN :caseIds
            GROUP BY ParentId
        ]) {
            lastInboundMap.put(
                (Id) ar.get('ParentId'),
                (DateTime) ar.get('maxDate')
            );
        }

        List<Case> casesToClose = new List<Case>();

        for (Case c : scope) {
            DateTime lastInbound = lastInboundMap.get(c.Id);

            if (
                lastInbound != null &&
                lastInbound < System.now().addDays(-7)
            ) {
                c.Status = 'Closed';
                casesToClose.add(c);
            }
        }

        if (!casesToClose.isEmpty()) {
            update casesToClose;
        }
    }

    global void finish(Database.BatchableContext bc) {
    }
}