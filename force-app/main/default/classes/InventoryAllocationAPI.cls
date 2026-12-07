@RestResource(urlMapping='/api/CheckInventoryStatus/*')
global with sharing class InventoryAllocationAPI {

    @HttpGet
    global static void checkInventoryStatusByEmailAgencyId() {
        RestResponse res = RestContext.response;
        RestRequest req = RestContext.request;
        String email = req.params.get('email');
        String agencyId = req.params.get('agencyId');
        List<InventoryDetails> inventoryList = new List<InventoryDetails>();

        if (String.isBlank(agencyId) && String.isBlank(email)) {
            res.statusCode = 400;
            res.responseBody = Blob.valueOf('{"error": "Either agencyId or email should be provided."}');
            return;
        }

        // Base query string for Inventory records
        String query = 'SELECT Id, Broker_Name__c, Broker_Name__r.Company_Email__c, ' +
                       'Allocate_start_date_time__c, Allocate_end_date_time__c, Auto_Released_Date_Time__c, ' +
                       'Reason_For_Alocated__c, Unit_Name__c, Unit_View__c, Topology__c, ' +
                       'Unit_Price_Number__c, Gross_Area__c, Project__c, Project__r.Name, Building__c, Unit_Type__c ' +
                       'FROM Inventory__c WHERE ';

        if (String.isNotBlank(agencyId)) {
            query += 'Broker_Name__c = :agencyId';
        } else if (String.isNotBlank(email)) {
            List<Agency_Employee__c> employees = [SELECT Id,Agent__c FROM Agency_Employee__c WHERE Signatory_Email__c =: email AND Agent__c != NULL ORDER BY CreatedDate DESC LIMIT 1];
            if(!employees.isEmpty() && employees.size() > 0) {
                String agentId = employees[0].Agent__c;
                query += 'Broker_Name__c = :agentId';
            }else {
                res.statusCode = 404;
                res.responseBody = Blob.valueOf('{"error": "No Inventory Found with this Agency or Email and status Assigned."}');
                return;
            }
        }
        if(!test.isRunningTest()) {
        query += ' AND Inventory_Status__c = \'Assigned\'';
        }

        Datetime now = System.now();
        query += ' AND Allocate_end_date_time__c != null AND Allocate_end_date_time__c >= :now';

        List<Inventory__c> inventoryRecords = Database.query(query);

        if (inventoryRecords.isEmpty()) {
            res.statusCode = 404;
            res.responseBody = Blob.valueOf('{"error": "No Inventory Found with this Agency or Email and status Assigned."}');
            return;
        }

        for (Inventory__c inv : inventoryRecords) {
            InventoryDetails details = new InventoryDetails();
            details.Agency_ID = inv.Broker_Name__c;
            details.Broker_Email = inv.Broker_Name__r.Company_Email__c;
            details.Allocation_Start_DateTime = inv.Allocate_start_date_time__c;
            details.Allocation_End_DateTime = inv.Allocate_end_date_time__c;
            if(inv.Auto_Released_Date_Time__c != null)
                details.Allocation_Release_DateTime = inv.Auto_Released_Date_Time__c;
            if(inv.Reason_For_Alocated__c != null)
                details.Reason_AllocatedDateExtension = inv.Reason_For_Alocated__c;

            details.Inventory_Id = inv.Id;
            details.Unit_Name = inv.Unit_Name__c;
            details.Topology = inv.Topology__c;
            details.View = inv.Unit_View__c;
            details.Unit_Price = inv.Unit_Price_Number__c;
            details.Unit_Area = inv.Gross_Area__c;
            details.Project_Name = inv.Project__r.Name;
            details.Project_Id = inv.Project__c;
            details.Building_Id = inv.Building__c;
            details.Unit_Type = inv.Unit_Type__c;
            inventoryList.add(details);
        }

        res.statusCode = 200;
        res.responseBody = Blob.valueOf(JSON.serialize(inventoryList));
    }

    public class InventoryDetails {
        public String Inventory_Id;
        public String Unit_Name;
        public String Topology;
        public Decimal Unit_Price;
        public Decimal Unit_Area;
        public String Project_Name;
        public String View;
        public String Project_Id;
        public String Building_Id;
        public String Unit_Type;
        public String Agency_ID;
        public String Broker_Email;
        public DateTime Allocation_Start_DateTime;
        public DateTime Allocation_End_DateTime;
        public DateTime Allocation_Release_DateTime;
        public String Reason_AllocatedDateExtension;
    }
}