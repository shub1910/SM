public with sharing class GenerateAgencyRenewalControleer {
    @InvocableMethod(label='Generate Agency Renewal Document' description='Generate Agency Renewal Document')
    public static void generateAgencyRenewalDoc(List<Requests> requestList) {
        Set<Id> agencyIds=new Set<Id>();
        agencyIds.add(requestList[0].AgencyRecordId);
        CreateDrawloopDoc.createDoc(agencyIds, '1291', null,null,'Agency_Renewal');
    }
    public class Requests {
        @InvocableVariable(label='Agency records' description='AgencyFromFlow' required = true)
        public Id  AgencyRecordId;
    }
}