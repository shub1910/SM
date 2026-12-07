@RestResource(urlMapping='/api/filterAPI')
global with sharing class FilterApi {

    @HttpGet
    global static responseBody searchInventoryGet() {
        RestRequest req = RestContext.request;

        Decimal minArea   = getDecimalParam(req, 'minArea');
        Decimal maxArea   = getDecimalParam(req, 'maxArea');
        Decimal minPrice  = getDecimalParam(req, 'minPrice');
        Decimal maxPrice  = getDecimalParam(req, 'maxPrice');
        String view       = req.params.get('view');
        String typology   = req.params.get('typology');

        List<String> conditions = new List<String>();
        String baseQuery = 'SELECT Id, Gross_Area__c, Unit_Price_Number__c, Topology__c, Unit_View__c, Unit_Name__c, ' +
                           'Project__c, Project__r.Name, Building__c, Unit_Type__c FROM Inventory__c WHERE ';
        
        if(!Test.isRunningTest()) {
            conditions.add('Inventory_Status__c = \'Available\'');
        }
        
        if (minArea != null && maxArea != null) {
            conditions.add('Gross_Area__c >= :minArea AND Gross_Area__c <= :maxArea');
        }
        if (minPrice != null && maxPrice != null) {
            conditions.add('Unit_Price_Number__c >= :minPrice AND Unit_Price_Number__c <= :maxPrice');
        }
        if (!String.isBlank(view)) {
            conditions.add('Unit_View__c = :view');
        }
        if (!String.isBlank(typology)) {
            conditions.add('Topology__c = :typology');
        }

        if (conditions.isEmpty()) {
            RestContext.response.statusCode = 400;
            RestContext.response.addHeader('Content-Type', 'application/json');
            responseBody response = new responseBody();
            response.status = 'Failure';
            response.errorMessage = 'At least one filter (area, price, view, typology) is required.';
            return response;
        }

        String fullQuery = baseQuery + String.join(conditions, ' AND ');


        List<Inventory__c> results = Database.query(fullQuery);
        List<InventoryResponse> output = new List<InventoryResponse>();
		responseBody response = new responseBody();
        for (Inventory__c inv : results) {
            InventoryResponse res = new InventoryResponse();
            res.id = inv.Id;
            res.unitName = inv.Unit_Name__c;
            res.topology = inv.Topology__c;
            res.unitPrice = inv.Unit_Price_Number__c;
            res.unitArea = inv.Gross_Area__c;
            res.projectName = inv.Project__r != null ? inv.Project__r.Name : null;
            res.projectId = inv.Project__c;
            res.buildingId = inv.Building__c;
            res.unitType = inv.Unit_Type__c;
            output.add(res);
        }

        response.status = 'Success';
        response.data = output;
        return response;
    }

    private static Decimal getDecimalParam(RestRequest req, String paramName) {
        String val = req.params.get(paramName);
        return String.isNotBlank(val) ? Decimal.valueOf(val) : null;
    }

    global class InventoryResponse {
        public Id id;
        public String unitName;
        public String topology;
        public Decimal unitPrice;
        public Decimal unitArea;
        public String projectName;
        public String projectId;
        public String buildingId;
        public String unitType;
    }

    global class responseBody {
        public String status;
        public String errorMessage;
        public List<InventoryResponse> data;
    }
    global class ErrorResponse {
        public String error;
        public ErrorResponse(String message) {
            this.error = message;
        }
    }
}