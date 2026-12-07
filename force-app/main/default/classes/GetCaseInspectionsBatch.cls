/*******************************************************************************************
 * Class Name: GetCaseInspectionsBatch
 * Description: Batch class to get inspections from the API and upsert to the Snags related to customer unit
 * Created By: DX Future Tech team
 * Created On: 18-07-2025
 ******************************************************************************************/
public with sharing class GetCaseInspectionsBatch implements Database.Batchable<sObject>, Database.AllowsCallouts, Schedulable{
    
    public Database.QueryLocator start(Database.BatchableContext bc){
        return Database.getQueryLocator([SELECT Id,Existing_Customer_Unit__c, RecordType.Name, Status, Existing_Customer_Unit__r.Name 
                                        FROM Case 
                                        WHERE RecordType.Name ='Handover' 
                                        AND Status NOT IN ('Closed', 'Cancelled','Rejected')
                                        AND Existing_Customer_Unit__c != NULL]);
    }

    public static void execute(Database.BatchableContext bc, List<Case> cases){
        Set<Id> customerUnitIds = new Set<Id>();
        Map<String, Id> customerUnitNameVsCaseId = new Map<String, Id>();
        List<SNAGs__c> snagsToUpsert = new List<SNAGs__c>();
        for(Case caseRecord : cases){
            if(caseRecord.Existing_Customer_Unit__c != null){
                customerUnitIds.add(caseRecord.Existing_Customer_Unit__c);
                customerUnitNameVsCaseId.put(caseRecord.Existing_Customer_Unit__r.Name, caseRecord.Id);
            }
        }
        if(customerUnitIds.isEmpty()){
            return;
        }
        Map<String, Customer_Unit__c> customerUnitMap = new Map<String, Customer_Unit__c>();
        for(Customer_Unit__c customerUnit : [SELECT Id, Name, Unit_Active__c FROM Customer_Unit__c WHERE Id IN:customerUnitIds AND Unit_Active__c = 'Yes']){
                customerUnitMap.put(customerUnit.Name, customerUnit);
        }

        //make api callout
        DateTime today = DateTime.now();
        DateTime oneYearAgo = today.addYears(-1);
        String dateSyncFrom = EncodingUtil.urlEncode(oneYearAgo.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\''), 'UTF-8');
        String dateSyncTo = EncodingUtil.urlEncode(today.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\''), 'UTF-8');
        String endPoint = 'callout:SamanaAPI/GetInspections'
                          +'?DateSync=' + dateSyncFrom
                          +'&DateSyncTo=' + dateSyncTo
                          +'&key=ATT8GgwOxvLwsriiW%2bYPatPXUoKLrts0';
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setEndpoint(endPoint);
        req.setMethod('GET');
        HttpResponse response = http.send(req);
        if(response.getStatusCode()==200){
            List<Object> inspectionData = (List<Object>)JSON.deserializeUntyped(response.getBody());
            for(Object inspection : inspectionData){
                Map<String, Object> inspectionMap = (Map<String, Object>)inspection;
                String unitName = (String)inspectionMap.get('PlanTitle');
                String status = (String)inspectionMap.get('CurrentStatus');
                Integer openIssues = (Integer)inspectionMap.get('OpenIssues');
                Integer closedIssues = (Integer)inspectionMap.get('ClosedIssues');
                Integer fpid = (Integer)inspectionMap.get('FPID');
                String inits = (String)inspectionMap.get('Inits');
                Integer totalIssues = (Integer)inspectionMap.get('IssueAttachments');
                String fullName = (String)inspectionMap.get('Fullname');
                Integer signedOffIssues = (Integer)inspectionMap.get('SignedoffIssues');
                String lastUpdatedStr = (String)inspectionMap.get('LastUpdated');
                String srfCreatedDateStr = (String)inspectionMap.get('Datestamp');
                DateTime lastUpdate;
                if (lastUpdatedStr != null) {
                    // Convert from ISO to Apex-compatible format
                    lastUpdatedStr = lastUpdatedStr.replace('T', ' ');
                    if (lastUpdatedStr.contains('.')) {
                        lastUpdatedStr = lastUpdatedStr.substring(0, lastUpdatedStr.indexOf('.'));
                    }
                    lastUpdate = DateTime.valueOf(lastUpdatedStr);
                }
                DateTime srfCreatedDate;
                if(srfCreatedDateStr != null){
                    srfCreatedDateStr = srfCreatedDateStr.replace('T', ' ');
                    if(srfCreatedDateStr.contains('.')){
                        srfCreatedDateStr = srfCreatedDateStr.substring(0, srfCreatedDateStr.indexOf('.') );
                    }
                    srfCreatedDate = DateTime.valueOf(srfCreatedDateStr);
                }
                if(unitName != null && customerUnitMap.containsKey(unitName)){
                    Customer_Unit__c cUnit = customerUnitMap.get(unitName);
                    Id caseId = customerUnitNameVsCaseId.get(unitName);
                    SNAGs__c snagRecord = new SNAGs__c();
                    snagRecord.Customer_Unit__c = cUnit.Id;
                    snagRecord.Customer_Unit_Name__c = unitName; //acts as the external reference
                    snagRecord.Name = unitName;
                    snagRecord.Status__c = status;
                    snagRecord.FPId__c = fpid;
                    snagRecord.Inits__c = inits;
                    snagRecord.Open_Issues__c = openIssues;
                    snagRecord.Closed_Issues__c = closedIssues;
                    snagRecord.Total_Issues__c = totalIssues;
                    snagRecord.Full_Name_Onsite__c = fullName;
                    snagRecord.Last_Update_Onsite__c = lastUpdate;
                    snagRecord.Signed_off_Issues__c = signedOffIssues;
                    snagRecord.SRF_Created_Date__c = srfCreatedDate;
                    if(caseId != null){
                        snagRecord.Case__c = caseId;
                    }
                    snagsToUpsert.add(snagRecord);
                }
            }
        }
        if(!snagsToUpsert.isempty()){
            upsert snagsToUpsert Customer_Unit_Name__c;
        }
    }

    public static void finish(Database.BatchableContext bc){

    }

    //Schedule the batch class
    public void execute(SchedulableContext sc){
        Database.executeBatch(this, 50);
    }
}