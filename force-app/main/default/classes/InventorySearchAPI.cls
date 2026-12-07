@RestResource(urlMapping='/inventorySearch/v1/*')
global with sharing class InventorySearchAPI {

    private static final Integer MAX_RECORDS = 50000;
    private static final String UNIT_NAME_KEY = 'unit_name_matches';
    private static final String INVENTORY_CODE_KEY = 'inventory_code_matches';
    private static final String TYPOLOGY_KEY = 'typology_matches';

    @HttpGet
    global static void searchInventories() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;

        try {
            String keyword = req.params.get('keyword');

            if (String.isBlank(keyword)) {
                res.statusCode = 400;
                res.responseBody = Blob.valueOf('{"error": "Missing search keyword"}');
                return;
            }

            String keywordLower = keyword.toLowerCase();

            List<Inventory__c> allInventories = [
                SELECT Id, Name, Unit_Name__c, Topology__c, Unit_Price_Number__c, Inventory_Status__c, Gross_Area__c,
                       Project__c, Project__r.Name, Building__c, Unit_Type__c
                FROM Inventory__c
                LIMIT :MAX_RECORDS
            ];

            List<Inventory__c> unitNameMatches = new List<Inventory__c>();
            List<Inventory__c> inventoryCodeMatches = new List<Inventory__c>();
            List<Inventory__c> typologyMatches = new List<Inventory__c>();

            for (Inventory__c inv : allInventories) {
                try {
                    if (inv.Unit_Name__c != null && inv.Inventory_Status__c == 'available' && inv.Unit_Name__c.toLowerCase().contains(keywordLower)) {
                        unitNameMatches.add(inv);
                    }
                    if (inv.Name != null && inv.Inventory_Status__c == 'available' && inv.Name.toLowerCase().contains(keywordLower)) {
                        inventoryCodeMatches.add(inv);
                    }
                    if (inv.Topology__c != null && inv.Inventory_Status__c == 'available' && inv.Topology__c.toLowerCase().contains(keywordLower)) {
                        typologyMatches.add(inv);
                    }
                } catch (Exception ex) {
                }
            }

            Map<String, Object> response = new Map<String, Object>();
            response.put(UNIT_NAME_KEY, formatResult(unitNameMatches));
            response.put(INVENTORY_CODE_KEY, formatResult(inventoryCodeMatches));
            response.put(TYPOLOGY_KEY, formatResult(typologyMatches));
            res.statusCode = 200;
            res.responseBody = Blob.valueOf(JSON.serialize(response));

        } catch (Exception e) {
            res.statusCode = 500;
            res.responseBody = Blob.valueOf('{"error": "Internal Server Error"}');
        }
    }

    //Format Result using Wrapper
    private static List<InventoryWrapper> formatResult(List<Inventory__c> invList) {
        List<InventoryWrapper> formatted = new List<InventoryWrapper>();
        for (Inventory__c inv : invList) {
            formatted.add(new InventoryWrapper(inv));
        }
        return formatted;
    }

    //Wrapper Class
    public class InventoryWrapper {
        public Id Inventory_ID;
        public String Unit_Name;
        public String Typology;
        public Decimal Unit_Price;
        public Decimal Unit_Area;
        public String Project_Name;
        public Id Project_ID;
        public Id Building_ID;
        public String Unit_Type;

        public InventoryWrapper(Inventory__c inv) {
            this.Inventory_ID = inv.Id;
            this.Unit_Name = inv.Unit_Name__c;
            this.Typology = inv.Topology__c;
            this.Unit_Price = inv.Unit_Price_Number__c;
            this.Unit_Area = inv.Gross_Area__c;
            this.Project_Name = inv.Project__r != null ? inv.Project__r.Name : null;
            this.Project_ID = inv.Project__c;
            this.Building_ID = inv.Building__c;
            this.Unit_Type = inv.Unit_Type__c;
        }
    }
}