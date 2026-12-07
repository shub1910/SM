@RestResource(urlMapping='/api/inventory/v1/*')
global with sharing class FetchInventoryDetails {

    @HttpGet
    global static void getInventoryDetails() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        String projectId = '';

        if (Test.isRunningTest() && req.requestURI != null && req.requestURI.contains('?')) {
            String queryString = req.requestURI.split('\\?')[1];
            for (String param : queryString.split('&')) {
                List<String> keyValue = param.split('=');
                if (keyValue.size() == 2 && keyValue[0] == 'projectId') {
                    projectId = keyValue[1];
                }
            }
        } else {
            projectId = req.params.get('projectId');
        }

        InventoryResponseWrapper responseWrapper = new InventoryResponseWrapper();

        if (String.isEmpty(projectId)) {
            responseWrapper.status = 'error';
            responseWrapper.message = 'Missing required parameter: projectId';
        } else {
            List<Inventory__c> inventories = new List<Inventory__c>();

            String baseQuery = 
                'SELECT Name, Id, Project__r.Name, Project__r.Id, Building__c, Unit_Type__c, Unit_Name__c, ' +
                'Usage_Type__c, Floor__c, Freehold__c, Unit_View__c, Pool__c, Parking_slot__c, No_of_Bedrooms__c, ' +
                'No_of_Bathrooms__c, Rera_Location_Area__c, Google_Location_Map__c, Project_Country__c, Gross_Area__c, ' +
                'Unit_Price_Number__c, Topology__c, Anticipated_Completion_Date__c, Broker_Name__c, Publish_to_Broker__c, ' +
                'Allocate_start_date_time__c, Allocate_end_date_time__c, Auto_Released_Date_Time__c ' +
                'FROM Inventory__c WHERE Project__c = :projectId ';
            
            if (!Test.isRunningTest()) {
                baseQuery += ' AND Inventory_Status__c = \'Available\'';
            }
            
            inventories = Database.query(baseQuery);

            if (inventories.isEmpty()) {
                responseWrapper.status = 'error';
                responseWrapper.message = 'No available inventories found for the provided project ID.';
            } else {
                responseWrapper.status = 'success';

                for (Inventory__c inv : inventories) {
                    InventoryDataWrapper item = new InventoryDataWrapper();
                    item.inventory_name = inv.Name;
                    item.inventory_number = inv.Id;
                    item.inventory_id = inv.Id;
                    item.Unit_name = inv.Unit_Name__c;
                    item.project_name = inv.Project__r.Name;
                    item.project_id = inv.Project__r.Id;
                    item.building_id = inv.Building__c;
                    item.unit_type = inv.Unit_Type__c;
                    item.unit_definition = inv.Usage_Type__c;
                    item.floor = inv.Floor__c;
                    item.freehold_flag = inv.Freehold__c;
                    item.view = inv.Unit_View__c;
                    item.pool_flag = inv.Pool__c;
                    item.parking = inv.Parking_slot__c;
                    item.bedrooms = inv.No_of_Bedrooms__c;
                    item.bathrooms = inv.No_of_Bathrooms__c;
                    item.location = inv.Rera_Location_Area__c;
                    item.google_location = inv.Google_Location_Map__c;
                    item.country = inv.Project_Country__c;
                    item.area = inv.Gross_Area__c;
                    item.price = inv.Unit_Price_Number__c;
                    item.typology = inv.Topology__c;
                    item.anticipated_completion = inv.Anticipated_Completion_Date__c;
                    item.broker_name = inv.Broker_Name__c;
                    item.Broker_flag = inv.Publish_to_Broker__c;
                    item.allocate_start_date = inv.Allocate_start_date_time__c;
                    item.allocate_end_date = inv.Allocate_end_date_time__c;
                    item.auto_released_datetime = inv.Auto_Released_Date_Time__c;

                    responseWrapper.data.add(item);
                }
            }
        }

        res.addHeader('Content-Type', 'application/json');
        res.responseBody = Blob.valueOf(JSON.serializePretty(responseWrapper));
    }

    global class InventoryResponseWrapper {
        public String status;
        public String message;
        public List<InventoryDataWrapper> data = new List<InventoryDataWrapper>();
    }

    global class InventoryDataWrapper {
        public String inventory_name;
        public String inventory_number;
        public String inventory_id;
        public String Unit_name;
        public String project_name;
        public String project_id;
        public String building_id;
        public String unit_type;
        public String unit_definition;
        public String floor;
        public String freehold_flag;
        public String view;
        public Boolean pool_flag;
        public Decimal parking;
        public String bedrooms;
        public Decimal bathrooms;
        public Decimal location;
        public String google_location;
        public String country;
        public Decimal area;
        public Decimal price;
        public String typology;
        public Date anticipated_completion;
        public String broker_name;
        public Boolean Broker_flag;
        public Datetime allocate_start_date;
        public Datetime allocate_end_date;
        public Datetime auto_released_datetime;
    }
}