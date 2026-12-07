public with sharing class InventoryBookingControllerClone {
    // Constants
    private static final String STATUS_AVAILABLE = 'Available';
    private static final String STATUS_RESERVED = 'Reserved';
    private static final String STATUS_PRE_RESERVED = 'Pre-reserved';
    private static final String DEAL_STATUS_UNDER_APPROVAL = 'Under Approval';
    private static final String DEAL_STATUS_UNDER_VERIFICATION = 'Under Verification';
    
    // Wrapper Classes
    public class BookingResult {
        @AuraEnabled public Boolean isSuccess { get; set; }
        @AuraEnabled public String inventoryId { get; set; }
        @AuraEnabled public String salesBookingId { get; set; }
        @AuraEnabled public String error { get; set; }
    }
    
    public class BookingRequest {
        @AuraEnabled public Inventory__c inventory { get; set; }
        @AuraEnabled public Decimal newTokenAmount { get; set; }
        @AuraEnabled public String selectedPaymentPlan { get; set; }
        @AuraEnabled public Decimal otherCharges { get; set; }
        @AuraEnabled public Decimal regisFees { get; set; }
        @AuraEnabled public Decimal sellingPrice { get; set; }
        @AuraEnabled public Decimal netAmount { get; set; }
    }
    
    // Main Methods
    @AuraEnabled
    public static List<Project__c> getInventoryData() {
        try {
            List<Building__c> buildings = [
                SELECT Id, Project__c, 
                    (SELECT Id FROM Inventories__r 
                     WHERE (Inventory_Status__c = :STATUS_AVAILABLE 
                           AND Is_Under_Approval__c = FALSE) 
                     OR Generic_Inventory__c = TRUE)
                FROM Building__c 
                WHERE Project__r.Active_Property__c = TRUE
            ];
            
            Set<Id> projectIds = new Set<Id>();
            for(Building__c building : buildings) {
                if(!building.Inventories__r.isEmpty()) {
                    projectIds.add(building.Project__c);
                }
            }
            
            if(!projectIds.isEmpty()) {
                return [SELECT Id, Name FROM Project__c WHERE Id IN :projectIds];
            }
            return new List<Project__c>();
            
        } catch(Exception e) {
            throw new AuraHandledException('Error fetching inventory data: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static List<Building__c> getBuildings(String projectId) {
        try {
            List<Building__c> buildingList = new List<Building__c>();
            for(Building__c building : [
                SELECT Id, Name, Project__c, Building_Code__c, 
                    (SELECT Id FROM Inventories__r 
                     WHERE (Inventory_Status__c = :STATUS_AVAILABLE 
                           AND Is_Under_Approval__c = FALSE) 
                     OR Generic_Inventory__c = TRUE)
                FROM Building__c 
                WHERE Project__c = :projectId
            ]) {
                if(!building.Inventories__r.isEmpty()) {
                    building.Name = building.Building_Code__c != null ? 
                        building.Name + '-' + building.Building_Code__c : 
                        building.Name;
                    buildingList.add(building);
                }
            }
            return buildingList;
            
        } catch(Exception e) {
            throw new AuraHandledException('Error fetching buildings: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static List<Floor__c> getFloors(String buildingId) {
        try {
            return [SELECT Id, Name 
                    FROM Floor__c 
                    WHERE Building__c = :buildingId 
                    ORDER BY Name];
        } catch(Exception e) {
            throw new AuraHandledException('Error fetching floors: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static List<Inventory__c> getFilteredUnits(InventoryFilterWrapper filterWrapper, String invStatus) {
        try {
            String query = buildFilterQuery(filterWrapper, invStatus);
            return Database.query(query);
        } catch(Exception e) {
            throw new AuraHandledException('Error filtering units: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static selectedInventoriesWrapper getSelectedInventoriesData(
        List<String> selectedInventoriesId, 
        String selectedBuildingId
    ) {
        try {
            selectedInventoriesWrapper wrapper = new selectedInventoriesWrapper();
            wrapper.paymentPlans = getPaymentPlans(selectedBuildingId);
            wrapper.inventories = getInventoryDetails(selectedInventoriesId);
            return wrapper;
            
        } catch(Exception e) {
            throw new AuraHandledException('Error fetching selected inventory data: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static List<BookingResult> createBulkSalesBookings(
        List<BookingRequest> inventoryList,
        TokenPaymentDetails tokenDetails,
        List<BuyerDetails> buyers,
        DealSplitDetails dealSplits,
        AgencyDetails agencyDetails
    ) {
        List<BookingResult> results = new List<BookingResult>();
        
        // Process each inventory in separate transactions
        for(BookingRequest req : inventoryList) {
            BookingResult result = new BookingResult();
            result.inventoryId = req.inventory.Id;
            
            Savepoint sp = Database.setSavepoint();
            try {
                // Create Sales Booking
                Sales_Booking__c booking = createSalesBooking(req, tokenDetails, dealSplits, agencyDetails);
                insert booking;
                
                // Create Customer Unit
                Customer_Unit__c unit = createCustomerUnit(req, booking.Id);
                insert unit;
                
                // Create Related Records
                createRelatedRecords(unit, booking, req, buyers);
                
                result.isSuccess = true;
                result.salesBookingId = booking.Id;
                
            } catch(Exception e) {
                Database.rollback(sp);
                result.isSuccess = false;
                result.error = e.getMessage();
            }
            
            results.add(result);
        }
        
        return results;
    }
    
    // Helper Methods
    private static String buildFilterQuery(InventoryFilterWrapper filter, String invStatus) {
        String baseQuery = 'SELECT Id, Name, Unit_Code__c, No_of_Bedrooms__c, ' +
            'Saleable_Area_sq_ft__c, Project__r.Project_Currency__c, ' +
            'Unit_Price_Number__c, Token_Amount_Number__c, Unit_Type__c, ' +
            'Project__r.Name, User__r.Name, Floor__c, Floor__r.Name ' +
            'FROM Inventory__c WHERE ';
            
        List<String> conditions = new List<String>{
            'Inventory_Status__c = :STATUS_AVAILABLE',
            'Is_Under_Approval__c = FALSE'
        };
        
        if(filter.property != null) {
            conditions.add('Project__c = \'' + String.escapeSingleQuotes(filter.property) + '\'');
        }
        
        if(filter.building != null) {
            conditions.add('Building__c = \'' + String.escapeSingleQuotes(filter.building) + '\'');
        }
        
        if(filter.floor != null) {
            conditions.add('Floor__c = \'' + String.escapeSingleQuotes(filter.floor) + '\'');
        }
        
        if(filter.unitType != null) {
            conditions.add('Unit_Type__c = \'' + String.escapeSingleQuotes(filter.unitType) + '\'');
        }
        
        return baseQuery + String.join(conditions, ' AND ');
    }
    
    private static List<Payment_Plan__c> getPaymentPlans(String buildingId) {
        return [SELECT Id, Name, Default_Plan__c 
                FROM Payment_Plan__c 
                WHERE Building__c = :buildingId 
                AND Active__c = true 
                ORDER BY Default_Plan__c DESC, Name];
    }
    
    private static List<Inventory__c> getInventoryDetails(List<String> inventoryIds) {
        return [SELECT Id, Name, Unit_Code__c, Project__c, Project__r.Name,
                Unit_Price_Number__c, Token_Amount_Number__c, No_of_Bedrooms__c,
                Saleable_Area_sq_ft__c, Unit_Type__c, Min_Selling_Price__c
                FROM Inventory__c 
                WHERE Id IN :inventoryIds];
    }
    
    private static Sales_Booking__c createSalesBooking(
        BookingRequest req,
        TokenPaymentDetails tokenDetails,
        DealSplitDetails dealSplits,
        AgencyDetails agencyDetails
    ) {
        Sales_Booking__c booking = new Sales_Booking__c(
            No_of_Booked_Units__c = 1,
            Total_Booking_Amount_Number__c = req.inventory.Unit_Price_Number__c,
            Total_Token_Amount_Paid_Number__c = req.newTokenAmount,
            Deal_Submission_Date__c = Date.today(),
            Project__c = req.inventory.Project__c,
            EOI__c = tokenDetails.eoiReferenceNumber,
            Mode_of_Payment__c = tokenDetails.selectedPaymentMode,
            Deal_Expired_Date_and_Time__c = System.now().addHours(16),
            Sales_Manager__c = dealSplits.salesManagerId,
            Head_of_Sales__c = dealSplits.headOfSalesId,
            Agency__c = agencyDetails.agencyId,
            Unregistered_Agency_Name__c = agencyDetails.unregisteredAgencyName,
            Deal_Status__c = DEAL_STATUS_UNDER_VERIFICATION
        );
        
        return booking;
    }
    
    private static Customer_Unit__c createCustomerUnit(
        BookingRequest req, 
        Id bookingId
    ) {
        Customer_Unit__c unit = new Customer_Unit__c(
            Sales_Booking__c = bookingId,
            Inventory__c = req.inventory.Id,
            Token_Amount_Number__c = req.newTokenAmount,
            Unit_Price_Number__c = req.inventory.Unit_Price_Number__c,
            Other_Charges_Number__c = req.otherCharges,
            Registration_Fees_Number__c = req.regisFees,
            Selling_Price_Number__c = req.sellingPrice,
            Net_Amount_Number__c = req.netAmount,
            Status__c = STATUS_PRE_RESERVED
        );
        
        return unit;
    }
    
    private static void createRelatedRecords(
        Customer_Unit__c unit,
        Sales_Booking__c booking,
        BookingRequest req,
        List<BuyerDetails> buyers
    ) {
        List<SObject> recordsToInsert = new List<SObject>();
        
        // Create documents
        recordsToInsert.addAll(createDocuments(unit.Id, booking.Id));
        
        // Create payment plan records
        if(String.isNotBlank(req.selectedPaymentPlan)) {
            recordsToInsert.addAll(createPaymentPlanRecords(unit.Id, req));
        }
        
        if(!recordsToInsert.isEmpty()) {
            insert recordsToInsert;
        }
        
        // Create buyers
        createBuyerRecords(booking.Id, buyers);
    }
    
    private static List<Document__c> createDocuments(Id unitId, Id bookingId) {
        return new List<Document__c>{
            new Document__c(
                Sales_Booking__c = bookingId,
                Customer_Unit__c = unitId,
                Document_Type__c = 'Signed SPA'
            ),
            new Document__c(
                Sales_Booking__c = bookingId,
                Customer_Unit__c = unitId,
                Document_Type__c = 'Signed URRF'
            )
        };
    }
    
    private static List<SObject> createPaymentPlanRecords(
        Id unitId,
        BookingRequest req
    ) {
        List<SObject> records = new List<SObject>();
        
        Selected_Payment_Plan__c plan = new Selected_Payment_Plan__c(
            Customer_Unit__c = unitId,
            Payment_Plan__c = req.selectedPaymentPlan,
            Is_Active__c = true,
            Version__c = 1
        );
        records.add(plan);
        
        return records;
    }
    
    private static void createBuyerRecords(
        Id bookingId,
        List<BuyerDetails> buyers
    ) {
        List<Buyer__c> buyerRecords = new List<Buyer__c>();
        /*
        for(BuyerDetails buyer : buyers) {
            buyerRecords.add(new Buyer__c(
                Sales_Booking__c = bookingId,
                First_Name__c = buyer.firstName,
                Last_Name__c = buyer.lastName,
                Email__c = buyer.email,
                Phone__c = buyer.phone
            ));
        }*/
        
        if(!buyerRecords.isEmpty()) {
            insert buyerRecords;
        }
    }
    
    // Wrapper Classes
    public class InventoryFilterWrapper {
        @AuraEnabled public String property { get; set; }
        @AuraEnabled public String building { get; set; }
        @AuraEnabled public String floor { get; set; }
        @AuraEnabled public String unitType { get; set; }
    }
    
    public class selectedInventoriesWrapper {
        @AuraEnabled public List<Payment_Plan__c> paymentPlans { get; set; }
        @AuraEnabled public List<Inventory__c> inventories { get; set; }
    }
    
    public class TokenPaymentDetails {
        @AuraEnabled public String eoiReferenceNumber { get; set; }
        @AuraEnabled public String selectedPaymentMode { get; set; }
    }
    
    public class DealSplitDetails {
        @AuraEnabled public String salesManagerId { get; set; }
        @AuraEnabled public String headOfSalesId { get; set; }
    }
    
    public class AgencyDetails {
        @AuraEnabled public String agencyId { get; set; }
        @AuraEnabled public String unregisteredAgencyName { get; set; }
    }
    
    public class BuyerDetails {
        @AuraEnabled public String firstName { get; set; }
        @AuraEnabled public String lastName { get; set; }
        @AuraEnabled public String email { get; set; }
        @AuraEnabled public String phone { get; set; }
    }
}