@RestResource(urlMapping='/api/CustomDataAPI/*')
global with sharing class CustomDataForBrokerAPI{
    @HttpGet
    global static void handleGetRequests(){
        ResponseWrapper returnResponse = new ResponseWrapper();
        RestRequest req = RestContext.request;
        String path = req.requestURI;
        String pageNumStr  = req.params.get('page');
        String limitStr = req.params.get('limit');
        String projectId = req.params.get('projectId');
        String documentId = req.params.get('documentId');//Added by sujata
        Integer pageNum = String.isNotBlank(pageNumStr) ? Integer.valueOf(pageNumStr) : null;
        Integer limitToPage = String.isNotBlank(limitStr) ? Integer.valueOf(limitStr) : null;

        try {
            if(path.endsWith('/Project')){
                returnResponse = getProjects();
            }else if (path.endsWith('/Inventory')){
                returnResponse = getInventories();
            }else if(path.endsWith('/Buildings')){
                returnResponse = getBuildings();
            }else if(path.endsWith('/SalesBookings')){
                returnResponse = getSalesBookings(pageNum, limitToPage);
            }else if(path.endsWith('/BuildingInventories')){
                returnResponse = getInventoriesFromBuilding();
            }else if(path.endsWith('/ProjectInventories')){
                returnResponse =  getInventoriesByProject(projectId);
            }else if(path.endsWith('/BuildingCustomerUnits')){
                //returnResponse = getCustomerUnitsFromBuilding();// have to check using or not
            }else if(path.endsWith('/PropertyConsultant')){
                returnResponse = getPropertyConsultants();
            }else if(path.endsWith('/ProjectBuildings')){
                returnResponse = getBuildingsFromProject();
            }else if(path.endsWith('/PaymentPlans')){
                returnResponse = getPaymentPlansFromBuildings();
            }else if(path.endsWith('/PaymentSchedules')){
                returnResponse = getPaymentSchedules();
            }else if(path.endsWith('/DocumentWithBlob')){//Added By sujata
                returnResponse = getDocumentBlob();
            }else{
                returnResponse.isSuccess = false;
                returnResponse.statusCode = 400;
                returnResponse.message = 'Invalid endpoint.';
                returnResponse.TotalRecords = 0;
            }
        }catch(Exception e){
            returnResponse.setErrorResponse(e);
        }
        RestResponse res = RestContext.response;
        res.responseBody = Blob.valueOf(JSON.serializePretty(returnResponse)); //Added by Sujata
        res.addHeader('Content-Type', 'application/json');
    }

    public static ResponseWrapper getProjects() {
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<projectInfoWrapper> listData = new List<projectInfoWrapper>();
        List<projectInfoWrapper2> listData2 = new List<projectInfoWrapper2>();

        RestRequest req = RestContext.request;
        String recordId = req.params.get('id');

        try {
            String query = 'Select Id,OwnerId,Amenities__c,Marketing_Long_Description__c,Owner.Name,Name,Active_Property__c,Address_1__c,Address_Line_2__c,Anticipated_Handover_Date__c, '
                +'Country__c,Developer_Number__c,Operating_Unit__c,Operating_Unit__r.Name,Project_City__c,Project_Code__c,Project_Currency__c,Property_Status__c, '
                +'Seller_Name__c,Starting_Area_Sqft__c,Starting_Area_Sqmt__c,Token_Max_Value_Number__c,City__c, '
                +'Master_Developer__c,Google_Location_Map__c,Registered_Name__c,Token_Min_Value_Number__c,Appointment_Date__c,Appointment_Days__c, '
                +'End_Date__c,Project_Id_Foreign_Key__c,Average_Cost_Per_Unit__c,Discount_Price__c,Unit_Type_wise_Token_Amount__c,Approved_Affection_Plan__c, '
                +'RERA_Project_ID__c,Class__c, Context_Value__c, Is_Villa__c, Portfolio__c, Swift_Code__c, Tenure__c, Service_Charges__c, Civil_Defense_Available__c, '
                +'Charges_Calculation_Type__c, Account_IBAN__c, Assignment_Fee_Off_Plan__c, Assignment_Fee_Ready__c, Bank_Account_Name__c, Bank_Account_Number__c, Bank_Name__c, '
                +'Building_Completion_Certificate__c, Completion__c, Condition__c, Content_URL__c, District__c, Location__c, Master_Community_Arabic__c, Master_Community__c, '
                +'Master_Developer_Address_Arabic__c, Master_Developer_Address__c, Master_Developer_Arabic__c, Plot_Area_sqft__c, Plot_Number__c, Plot_Owner_Name__c, Project_Group__c, '
                +'Project_Name_Arabic__c, RERA_Location_Area__c, RERA_Project_Name__c, Seller_Name_Arabic__c, TRN__c, Zone__c, Ownership_Type__c, Bank_Branch__c, KSA_Project__c, '
                +'Penalty_Grace_Days__c, Sub_Community__c, Approved_by_Authority__c, Allow_SPA_Generation__c, Rate__c, Charges_Name__c, Title_Deed__c, '
                +'Flag_for_JV_Units__c, Bank_Account_Type__c, Bank_Remitter_ID__c, Business_Unit__c, Legal_Entity__c, Price__c, Unit_Plan__c, Seller_Email__c, '
                +'Marketing_Name__c,Marketing_Description__c,Marketing_Project_Status__c,Marketing_Anticipated_Completion_Date__c,Marketing_Typology__c,Marketing_View__c, '
                +'Marketing_EOI_Flag__c,Marketing_EOI_Date__c,Similar_Projects__c,Marketing_Min_Price__c,Marketing_Max_Price__c,Marketing_Min_Area__c,Marketing_Max_Area__c,'
                +'Near_by_15_min__c,Near_by_30_min__c,Near_by_60_min__c,Topology__c,Max_Bedrooms__c,Min_Bedrooms__c,Max_Bathrooms__c,Min_Bathrooms__c,Parking_slot__c,Unit_Type__c, '
                +'Usage_Type__c , (SELECT Id FROM Inventories__r WHERE Inventory_Status__c = \'Available\') '
    			+'FROM Project__c';
            query += ' LIMIT 1000';


            List<Project__c> projectList = Database.query(query);

            Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> documentMap = getMarketingDocuments(new Map<Id,Project__c>(projectList).keySet());
            Map<Id, List<CustomDataForBrokerAPI.AmenitiesWrapper>> amenitiesMap = getAmenities(new Map<Id,Project__c>(projectList).keySet());
            returnResponse.TotalRecords = projectList.size();

            //optimisation changes for fixing the error - Aggregate Query has too many rows for direct assignment, use for loop - Amar Mishra
            Map<Id, Integer> projectIdToInventoryCount = new Map<Id, Integer>();
            for (AggregateResult ar : [SELECT Project__c, COUNT(Id) invCount FROM Inventory__c WHERE Inventory_Status__c = 'Available'AND Project__c IN :new Map<Id,Project__c>(projectList).keySet() GROUP BY Project__c]){
                projectIdToInventoryCount.put((Id)ar.get('Project__c'), (Integer)ar.get('invCount'));
            }


            for(Project__c pro: projectList){
                projectInfoWrapper project = new projectInfoWrapper();
                project.Project_Id = pro.Id;
                project.MarketingLongDescription = pro.Marketing_Long_Description__c;
                project.Context_Value = pro.Context_Value__c;
                project.Is_Villa = pro.Is_Villa__c != null && pro.Is_Villa__c ? 'Yes' : 'No';
                project.Portfolio = pro.Portfolio__c;
                project.Swift_Code = pro.Amenities__c;
                project.Tenure = pro.Tenure__c;
                project.Service_Charges = pro.Service_Charges__c;
                project.Civil_Defense_Available = pro.Civil_Defense_Available__c != null && pro.Civil_Defense_Available__c ? 'Yes' : 'No';
                project.Charges_Calculation_Type = pro.Charges_Calculation_Type__c;
                project.Account_IBAN = pro.Account_IBAN__c;
                project.Assignment_Fee_Off_Plan = pro.Assignment_Fee_Off_Plan__c;
                project.Assignment_Fee_Ready = pro.Assignment_Fee_Ready__c;
                project.Bank_Account_Name = pro.Bank_Account_Name__c;
                project.Bank_Account_Number = pro.Bank_Account_Number__c;
                project.Bank_Name = pro.Bank_Name__c;
                project.Building_Completion_Certificate = pro.Building_Completion_Certificate__c != null ? String.valueOf(pro.Building_Completion_Certificate__c) : '';
                project.Completion = pro.Completion__c != null ? String.valueOf(pro.Completion__c) : '';
                project.Content_URL = pro.Content_URL__c;
                project.District = pro.District__c;
                project.Master_Community_Arabic = pro.Master_Community_Arabic__c;
                project.Master_Community = pro.Master_Community__c;
                project.Master_Developer_Address_Arabic = pro.Master_Developer_Address_Arabic__c;
                project.Master_Developer_Address = pro.Master_Developer_Address__c;
                project.Master_Developer_Arabic = pro.Master_Developer_Arabic__c;
                project.Plot_Area_sqft = pro.Plot_Area_sqft__c;
                project.Plot_Number = pro.Plot_Number__c;
                project.Plot_Owner_Name = pro.Plot_Owner_Name__c;
                project.Project_Group = pro.Project_Group__c;
                project.Project_Name_Arabic = pro.Project_Name_Arabic__c;
                project.RERA_Location_Area = pro.RERA_Location_Area__c != null ? String.valueOf(pro.RERA_Location_Area__c) : '';
                project.RERA_Project_Name = pro.RERA_Project_Name__c;
                project.Seller_Name_Arabic = pro.Seller_Name_Arabic__c;
                project.TRN = pro.TRN__c;
                project.Zone = pro.Zone__c;
                project.Ownership_Type = pro.Ownership_Type__c;
                project.Bank_Branch = pro.Bank_Branch__c;
                project.KSA_Project = pro.KSA_Project__c != null && pro.KSA_Project__c ? 'Yes' : 'No';
                project.Penalty_Grace_Days = pro.Penalty_Grace_Days__c != null ? String.valueOf(pro.Penalty_Grace_Days__c) : '';
                project.Sub_Community = pro.Sub_Community__c;
                project.Approved_by_Authority = pro.Approved_by_Authority__c != null && pro.Approved_by_Authority__c ? 'Yes' : 'No';
                project.Allow_SPA_Generation = pro.Allow_SPA_Generation__c != null && pro.Allow_SPA_Generation__c? 'Yes' : 'No';
                project.Project_Name = (pro.Marketing_Name__c != null) ? pro.Marketing_Name__c : pro.Name;
                project.Rate = pro.Rate__c;
                project.Charges_Name = pro.Charges_Name__c;
                project.Title_Deed = pro.Title_Deed__c;
                project.Flag_for_JV_Units = pro.Flag_for_JV_Units__c != null && pro.Flag_for_JV_Units__c ? 'Yes' : 'No';
                project.Bank_Account_Type = pro.Bank_Account_Type__c;
                project.Bank_Remitter_ID = pro.Bank_Remitter_ID__c;
                project.Business_Unit = pro.Business_Unit__c;
                project.Legal_Entity = pro.Legal_Entity__c;
                project.Price = pro.Price__c;
                project.Unit_Plan = pro.Unit_Plan__c != null ? pro.Unit_Plan__c.replaceAll('.*src="([^"]+)".*', '$1').replace('&amp;', '&') : null;
                project.Seller_Email = pro.Seller_Email__c;
                project.Description = pro.Marketing_Description__c;
                project.Marketing_Status = pro.Marketing_Project_Status__c;
                project.Expected_Completion_Date = pro.Marketing_Anticipated_Completion_Date__c != null ? String.valueOf(pro.Marketing_Anticipated_Completion_Date__c ): '';
                project.Start_Date = pro.Marketing_EOI_Date__c != null ? String.valueOf(pro.Marketing_EOI_Date__c) : '';
                project.Marketing_Typology = pro.Marketing_Typology__c;
                project.Marketing_View = pro.Marketing_View__c;
                project.Marketing_EOI_Flag = pro.Marketing_EOI_Flag__c != null && pro.Marketing_EOI_Flag__c ? 'Yes' : 'No';
                project.Similar_Projects = pro.Similar_Projects__c;
                project.Near_by_15min = pro.Near_by_15_min__c;
                project.Near_by_30min = pro.Near_by_30_min__c;
                project.Near_by_60min = pro.Near_by_60_min__c;
                project.Starting_Price = String.valueOf(pro.Marketing_Min_Price__c);
                project.Max_Price = pro.Marketing_Max_Price__c;
                project.Starting_Area_Sqft = String.valueOf(pro.Marketing_Min_Area__c);
                project.Max_Area_Sqft = pro.Marketing_Max_Area__c;
                project.Typology = pro.Topology__c;
                project.Max_Bedrooms = String.valueOf(pro.Max_Bedrooms__c);
                project.Min_Bedrooms = String.valueOf(pro.Min_Bedrooms__c);
                project.Max_Bathrooms = String.valueOf(pro.Max_Bathrooms__c);
                project.Min_Bathrooms = String.valueOf(pro.Min_Bathrooms__c);
                project.Parking_Slots = String.valueOf(pro.Parking_slot__c);
                project.Unit_Type = pro.Unit_Type__c;
                project.Unit_Defination = pro.Usage_Type__c;
                project.Active_Property = pro.Active_Property__c != null && pro.Active_Property__c ? 'Yes' : 'No';
                project.Address = pro.Address_1__c;
                project.Address_Line = pro.Address_Line_2__c;
                project.Anticipated_Handover_Date = pro.Anticipated_Handover_Date__c != null ? String.valueOf(pro.Anticipated_Handover_Date__c) : '';
                project.Appointment_Days = pro.Appointment_Days__c;
                project.Approved_Affection_Plan = pro.Approved_Affection_Plan__c;
                project.Average_Cost_Per_Unit = pro.Average_Cost_Per_Unit__c;
                project.City = pro.City__c;
                project.Developer_Number = pro.Developer_Number__c;
                project.Discount_Price = pro.Discount_Price__c;
                project.End_Date = pro.End_Date__c != null ? String.valueOf(pro.End_Date__c) : '';
                project.Google_Location_Map = pro.Google_Location_Map__c;
                project.Master_Developer = pro.Master_Developer__c;
                project.Operating_Unit = pro.Operating_Unit__r.Name;
                project.Project_City = pro.Project_City__c;
                project.Project_Code = pro.Project_Code__c;
                project.Project_Country = pro.Country__c;
                project.Project_Currency = pro.Project_Currency__c;
                project.Project_Id_Foreign_Key = pro.Project_Id_Foreign_Key__c;
                project.Project_Owner = pro.Owner.Name;
                project.Property_Status = pro.Property_Status__c;
                project.RERA_Project_ID = pro.RERA_Project_ID__c;
                project.Registered_Name = pro.Registered_Name__c;
                project.Seller_Name = pro.Seller_Name__c;
                project.Snagging_Appointment_Date = pro.Appointment_Date__c != null ? String.valueOf(pro.Appointment_Date__c) : '';
                project.Starting_Area_Sqmt = pro.Starting_Area_Sqmt__c;
                project.Token_Max_Value = pro.Token_Max_Value_Number__c;
                project.Token_Min_Value = pro.Token_Min_Value_Number__c;
                project.Unit_Type_wise_Token_Amount = pro.Unit_Type_wise_Token_Amount__c;
                project.documentDetails = documentMap.get(pro.Id);
                project.amenitiesDetails = amenitiesMap.get(pro.Id);
                project.Available_Inventory_Count = projectIdToInventoryCount.containsKey(pro.Id) ? projectIdToInventoryCount.get(pro.Id) : 0;
                listData.add(project);
            }
            returnResponse.projectDetails = listData;

            if(!listData.isEmpty()) returnResponse.setSuccessResponse(listData, 'Success');
        }catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }
        return returnResponse;
    }
    // Not using
    public static ResponseWrapper getCustomerUnitsFromBuilding(){

        ResponseWrapper returnResponse = new ResponseWrapper();
        List<CustomerUnitWrapper> listData = new List<CustomerUnitWrapper>();

        try {
            RestRequest req = RestContext.request;
            String recordId = req.params.get('id');

            if (String.isEmpty(recordId)) {
                returnResponse.isSuccess = false;
                returnResponse.message = 'Building ID is required';
                returnResponse.statusCode = 400;
                return returnResponse;
            }
            String query = 'SELECT Id, No_of_Bedrooms__c,Unit_Price_Number__c,Sellable_Area_Sqft__c,Status__c  FROM Customer_Unit__c ';

            if(!String.isEmpty(recordId)){
                query += ' WHERE Building__c = :recordId';
            }

            List<Customer_Unit__c> customerUnitList = Database.query(query);
            returnResponse.TotalRecords = customerUnitList.size();

            if(!customerUnitList.isEmpty()){
                for (Customer_Unit__c customerUnit : customerUnitList) {
                    CustomerUnitWrapper wrapper = new CustomerUnitWrapper();
                    wrapper.Unit_Id = customerUnit.Id;
                    wrapper.No_Bed_rooms = String.valueOf(customerUnit.No_of_Bedrooms__c);
                    wrapper.Unit_Price = String.valueOf(customerUnit.Unit_Price_Number__c);
                    wrapper.Sellable_Area_Sqft = String.valueOf(customerUnit.Sellable_Area_Sqft__c);
                    wrapper.Status = customerUnit.Status__c;
                    listData.add(wrapper);
                }
            }
            if(!listData.isEmpty()) returnResponse.setSuccessResponse(listData, 'Success');
        } catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }
        return returnResponse;
    }

    public static ResponseWrapper getInventories() {
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<inventoryInfoWrapper> listData = new List<inventoryInfoWrapper>();
        RestRequest req = RestContext.request;
        String recordId = req.params.get('id');
        Integer pageSize = Integer.valueOf(req.params.get('pageSize') != null ? req.params.get('pageSize') : '10');
        Integer pageNumber = Integer.valueOf(req.params.get('pageNumber') != null ? req.params.get('pageNumber') : '1');
        Integer offset = (pageNumber - 1) * pageSize;
        String query;

        try {
            query = 'Select Id, Name, Inventory_Status__c, No_of_Bedrooms__c, Topology__c, No_of_Bathrooms__c, Unit_Type__c, Saleable_Area_sq_ft__c, Saleable_Area_sqmt__c, Token_Amount_Number__c, '
                + 'Marketing_Description__c, Marketing_Project_Status__c, Marketing_EOI_Date__c, Marketing_Typology__c, Marketing_View__c, Unit_View__c, Marketing_EOI_Flag__c, '
                + 'Near_by_15_min__c, Near_by_30_min__c, Near_by_60_min__c,Unit_Plan_URL__c, Marketing_Min_Price__c, Marketing_Max_Price__c, Marketing_Min_Area__c, '
                + 'Marketing_Max_Area__c, Unit_Selling_Price__c, Token_Amount__c From Inventory__c ';

            if (!String.isEmpty(recordId)) {
                query += ' WHERE Id = :recordId AND Inventory_Status__c IN (\'Available\') LIMIT 1 ';
            }else{
                query += ' WHERE Inventory_Status__c IN (\'Available\') ORDER BY Name LIMIT :pageSize OFFSET :offset';
            }

            List<Inventory__c> inventoryList = Database.query(query);
            Integer totalCount = [SELECT COUNT() FROM Inventory__c WHERE Inventory_Status__c IN ('Available')];
            Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> documentMap = getMarketingDocuments(new Map<Id, Inventory__c>(inventoryList).keySet());
            returnResponse.TotalRecords = totalCount;

            if (!inventoryList.isEmpty()) {
                for (Inventory__c inv : inventoryList) {
                    inventoryInfoWrapper inventory = new inventoryInfoWrapper();
                    inventory.Inventory_Id = inv.Id;
                    inventory.Inventory_Name = inv.Name;
                    inventory.Inventory_Status = inv.Inventory_Status__c;
                    inventory.No_of_Bedrooms = inv.No_of_Bedrooms__c;
                    inventory.No_of_Bathrooms = inv.No_of_Bathrooms__c;
                    inventory.Unit_Type = inv.Unit_Type__c;
                    inventory.Area_sqft = inv.Saleable_Area_sq_ft__c;
                    inventory.Area_sqmt1 = inv.Saleable_Area_sqmt__c;
                    inventory.Unit_Selling_Price = inv.Unit_Selling_Price__c;
                    inventory.Unit_Plan_URL = inv.Unit_Plan_URL__c;
                    inventory.Marketing_Description = inv.Marketing_Description__c;
                    inventory.Marketing_Status = inv.Marketing_Project_Status__c;
                    inventory.Marketing_EOI_Date = inv.Marketing_EOI_Date__c != null ? String.valueOf(inv.Marketing_EOI_Date__c) : '';
                    inventory.Marketing_Typology = inv.Topology__c;
                    inventory.Marketing_View = inv.Unit_View__c;
                    inventory.Marketing_EOI_Flag = inv.Marketing_EOI_Flag__c != null && inv.Marketing_EOI_Flag__c ? 'Yes' : 'No';
                    inventory.Near_by_15min = inv.Near_by_15_min__c;
                    inventory.Near_by_30min = inv.Near_by_30_min__c;
                    inventory.Near_by_60min = inv.Near_by_60_min__c;
                    // Excluded Google_Location_Map__c to avoid Blob size error
                    inventory.Marketing_Min_Price = String.valueOf(inv.Marketing_Min_Area__c);
                    inventory.Marketing_Max_Price = String.valueOf(inv.Marketing_Max_Price__c);
                    inventory.Marketing_Min_Area = String.valueOf(inv.Marketing_Min_Area__c);
                    inventory.Marketing_Max_Area = String.valueOf(inv.Marketing_Max_Area__c);
                    inventory.documentDetails = documentMap.get(inv.Id);
                    inventory.Token_Amount = inv.Token_Amount__c; // Added by Manju
                    listData.add(inventory);
                }
            }
            Map<String, Object> paginationInfo = new Map<String, Object>{
                'pageSize' => pageSize,
                    'pageNumber' => pageNumber,
                    'totalPages' => Math.ceil(totalCount * 1.0 / pageSize),
                    'totalRecords' => totalCount
                    };
                        if (!listData.isEmpty()) {
                            returnResponse.setSuccessResponse(listData, 'Success');
                            returnResponse.paginationInfo = paginationInfo;
                        } else {
                            returnResponse.setSuccessResponse(new List<inventoryInfoWrapper>(), 'No records found');
                            returnResponse.paginationInfo = paginationInfo;
                        }
        } catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }

        return returnResponse;
    }
    //new method to fetch inventories by passing project Id as the parameter
    public static ResponseWrapper getInventoriesByProject(String projectId) {
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<inventoryInfoWrapper> listData = new List<inventoryInfoWrapper>();
        String query;
        try {
            if(String.isEmpty(projectId)) {
                returnResponse.isSuccess = false;
                returnResponse.message = 'project Id is required';
                returnResponse.statusCode = 400;
                return returnResponse;
            }

            // Corrected query - removed Marketing_Min_Price__c field
            query = 'Select Id,Name, Inventory_Status__c,Topology__c,No_of_Bedrooms__c,No_of_Bathrooms__c,Unit_Type__c,Saleable_Area_sq_ft__c,Saleable_Area_sqmt__c,Token_Amount__c,Token_Amount_Number__c,'
                +'Marketing_Description__c,Marketing_Project_Status__c,Marketing_EOI_Date__c,Unit_View__c,Marketing_Typology__c,Marketing_View__c,Marketing_EOI_Flag__c,'
                +'Near_by_15_min__c,Near_by_30_min__c,Near_by_60_min__c,Google_Location_Map__c,Marketing_Min_Area__c,Marketing_Max_Price__c,'
                +'Marketing_Max_Area__c, Unit_Selling_Price__c From Inventory__c '
                +'WHERE Project__c = :projectId AND Inventory_Status__c IN (\'Available\')';

            List<Inventory__c> inventoryList = Database.query(query);
            Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> documentMap = getMarketingDocuments(new Map<Id,Inventory__c>(inventoryList).keySet());
            returnResponse.TotalRecords = inventoryList.size();

            if(!inventoryList.isEmpty()) {
                for(Inventory__c inv: inventoryList) {
                    inventoryInfoWrapper inventory = new inventoryInfoWrapper();
                    inventory.Inventory_Id = inv.Id;
                    inventory.Inventory_Name = inv.Name;
                    inventory.Inventory_Status = inv.Inventory_Status__c;
                    inventory.No_of_Bedrooms = inv.No_of_Bedrooms__c;
                    inventory.No_of_Bathrooms = inv.No_of_Bathrooms__c;
                    inventory.Unit_Type = inv.Unit_Type__c;
                    inventory.Area_sqft = inv.Saleable_Area_sq_ft__c;
                    inventory.Area_sqmt1 = inv.Saleable_Area_sqmt__c;
                    inventory.Unit_Selling_Price = inv.Unit_Selling_Price__c;
                    inventory.Marketing_Description = inv.Marketing_Description__c;
                    inventory.Marketing_Status = inv.Marketing_Project_Status__c;
                    inventory.Marketing_EOI_Date = inv.Marketing_EOI_Date__c != null ? String.valueOf(inv.Marketing_EOI_Date__c) : '';
                    inventory.Marketing_Typology = inv.Topology__c;
                    inventory.Marketing_View = inv.Unit_View__c;
                    inventory.Marketing_EOI_Flag = inv.Marketing_EOI_Flag__c != null && inv.Marketing_EOI_Flag__c ? 'Yes' : 'No';
                    inventory.Near_by_15min = inv.Near_by_15_min__c;
                    inventory.Near_by_30min = inv.Near_by_30_min__c;
                    inventory.Near_by_60min = inv.Near_by_60_min__c;
                    inventory.Token_Amount = inv.Token_Amount__c;
                    inventory.Google_Location_Map = inv.Google_Location_Map__c;
                    inventory.Marketing_Max_Price = String.valueOf(inv.Marketing_Max_Price__c);
                    inventory.Marketing_Min_Area = String.valueOf(inv.Marketing_Min_Area__c);
                    inventory.Marketing_Max_Area = String.valueOf(inv.Marketing_Max_Area__c);

                    inventory.documentDetails = documentMap.get(inv.Id);
                    listData.add(inventory);
                }
            }
            if(!listData.isEmpty()){
                returnResponse.setSuccessResponse(listData, 'Success');
            }
            else {
                returnResponse.isSuccess = false;
                returnResponse.message = 'No available inventories found for the specified project';
                returnResponse.statusCode = 404;
            }
        } catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }

        return returnResponse;
    }
    //end of the method to fetch inventories by passing project Id as the parameter
    public static ResponseWrapper getInventoriesFromBuilding(){

        ResponseWrapper returnResponse = new ResponseWrapper();
        List<inventoryInfoWrapper> listData = new List<inventoryInfoWrapper>();

        try {
            RestRequest req = RestContext.request;
            String recordId = req.params.get('id');

            if (String.isEmpty(recordId)) {
                returnResponse.isSuccess = false;
                returnResponse.message = 'Building Id is required';
                returnResponse.statusCode = 400;
                return returnResponse;
            }
            String query = 'SELECT Id, Name, Gross_Area__c,Unit_View__c,Publish_to_Broker__c,Topology__c,Pool__c,Parking_slot__c,Unit_Price_Number__c,Unit_Price_AED_Number__c,Unit_Name__c,Inventory_Status__c, No_of_Bedrooms__c, No_of_Bathrooms__c, Unit_Type__c,Saleable_Area_sq_ft__c,Token_Amount__c, '
                +'Marketing_Description__c,Marketing_Project_Status__c,Unit_Plan_URL__c,Marketing_EOI_Date__c,Marketing_Typology__c,Marketing_EOI_Flag__c,'
                +'Near_by_15_min__c,Near_by_30_min__c,Near_by_60_min__c,Google_Location_Map__c,Marketing_Max_Price__c,Marketing_Min_Area__c,'
                +'Marketing_Max_Area__c,Saleable_Area_sqmt__c, Unit_Selling_Price__c,Available_Unit__c FROM Inventory__c ';

            if(!String.isEmpty(recordId) && !test.isRunningTest()){
                query += ' WHERE Building__c = :recordId AND Inventory_Status__c IN (\'Available\',\'Reserved\',\'Assigned\')';//Added by Debayan 19/08/2025
            }
            List<Inventory__c> inventoryList = Database.query(query);
            Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> documentMap = getMarketingDocuments(new Map<Id,Inventory__c>(inventoryList).keySet());
            returnResponse.TotalRecords = inventoryList.size();

            if(!inventoryList.isEmpty()){
                for (Inventory__c inv : inventoryList) {
                    inventoryInfoWrapper inventory = new inventoryInfoWrapper();
                    inventory.Inventory_Id = inv.Id;
                    inventory.Inventory_Name = inv.Unit_Name__c;
                    inventory.Inventory_Status = inv.Inventory_Status__c;
                    inventory.No_of_Bedrooms = inv.No_of_Bedrooms__c;
                    inventory.No_of_Bathrooms = inv.No_of_Bathrooms__c;
                    inventory.PublishBroker = inv.Publish_to_Broker__c;
                    inventory.Unit_Type = inv.Unit_Type__c;
                    inventory.Area_sqft = inv.Gross_Area__c;
                    inventory.Area_sqmt1 = inv.Saleable_Area_sqmt__c;
                    inventory.Unit_Selling_Price = inv.Unit_Price_Number__c;
                    inventory.Token_Amount = inv.Token_Amount__c;
                    inventory.Available_Unit = inv.Available_Unit__c;
                    inventory.Marketing_Description = inv.Marketing_Description__c;
                    inventory.Marketing_Status = inv.Marketing_Project_Status__c;
                    inventory.Marketing_EOI_Date = inv.Marketing_EOI_Date__c != null ? String.valueOf(inv.Marketing_EOI_Date__c) : '';
                    inventory.Marketing_Typology = inv.Topology__c;
                    inventory.Typology = inv.Topology__c;
                    inventory.Pool_Flag = inv.Pool__c;
                    Inventory.Parking_Slot = inv.Parking_slot__c;
                    inventory.Marketing_View = inv.Unit_View__c;
                    inventory.Marketing_EOI_Flag = inv.Marketing_EOI_Flag__c != null && inv.Marketing_EOI_Flag__c ? 'Yes' : 'No';
                    inventory.Near_by_15min = inv.Near_by_15_min__c;
                    inventory.Near_by_30min = inv.Near_by_30_min__c;
                    inventory.Near_by_60min = inv.Near_by_60_min__c;
                    inventory.Unit_Plan_URL = inv.Unit_Plan_URL__c;
                    inventory.Google_Location_Map = inv.Google_Location_Map__c;
                    inventory.Marketing_Min_Price = String.valueOf(inv.Marketing_Min_Area__c);
                    inventory.Marketing_Max_Price = String.valueOf(inv.Marketing_Max_Price__c);
                    inventory.Marketing_Min_Area = String.valueOf(inv.Marketing_Min_Area__c);
                    inventory.Marketing_Max_Area = String.valueOf(inv.Marketing_Max_Area__c);
                    inventory.documentDetails = documentMap.get(inv.Id);
                    //adding building and project information
                    listData.add(inventory);
                }
            }
            if(!listData.isEmpty()) returnResponse.setSuccessResponse(listData, 'Success');
        } catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }
        return returnResponse;
    }

    public static ResponseWrapper getBuildingsFromProject(){

        ResponseWrapper returnResponse = new ResponseWrapper();
        List<buildingsInfoWrapper2> listData2 = new List<buildingsInfoWrapper2>();
        RestRequest req = RestContext.request;
        String recordId = req.params.get('id');

        try{

            String query = 'Select Id,Name,OwnerId,Marketing_Name__c,Account_IBAN__c,Address__c,Building_Code__c,Completion_Date__c,Construction_Status__c,End_Date__c, '
                +'Marketing_Anticipated_Completion_Date__c,Estimated_Handover_Date__c,Handover_Date__c,Start_Date__c,Project__c,Token_Deposit_Timeout_in_hours__c, '
                +'Marketing_Description__c,Marketing_Project_Status__c,Marketing_EOI_Date__c,Marketing_Typology__c,Marketing_View__c,Marketing_EOI_Flag__c,'
                +'Near_by_15_min__c,Near_by_30_min__c,Near_by_60_min__c,Google_Location_Map__c,Marketing_Min_Price__c,Marketing_Max_Price__c,Marketing_Min_Area__c,'
                +'Marketing_Max_Area__c,Rera_Inspection_Date__c,Property_Height__c,Completion__c FROM Building__c WHERE Project__c =: recordId';

            List<Building__c> buildingsList = Database.query(query);
            Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> documentMap = getMarketingDocuments(new Map<Id,Building__c>(buildingsList).keySet());

            if(!buildingsList.isEmpty()){
                for(Building__c bu : buildingsList){
                    buildingsInfoWrapper2 building2 = new buildingsInfoWrapper2();
                    building2.Building_Id = bu.Id;
                    building2.Building_Owner = bu.OwnerId;
                    building2.Building_Name = bu.Name;
                    building2.Account_IBAN = bu.Account_IBAN__c;
                    building2.Address = bu.Address__c;
                    building2.Building_Code = bu.Building_Code__c;
                    building2.Completion_Date = bu.Completion_Date__c != null ? String.valueOf(bu.Completion_Date__c) : '';
                    building2.Construction_Status = bu.Construction_Status__c;
                    building2.End_Date = bu.End_Date__c != null ? String.valueOf(bu.End_Date__c) : '';
                    building2.Estimated_Completion_Date = bu.Marketing_Anticipated_Completion_Date__c != null ? String.valueOf(bu.Marketing_Anticipated_Completion_Date__c) : '';
                    building2.Estimated_Handover_Date = bu.Estimated_Handover_Date__c != null ? String.valueOf(bu.Estimated_Handover_Date__c) : '';
                    building2.Handover_Date = bu.Handover_Date__c != null ? String.valueOf(bu.Handover_Date__c) : '';
                    building2.Start_Date = bu.Start_Date__c != null ? String.valueOf(bu.Start_Date__c) : '';
                    building2.Token_Deposit_Timeout_in_hours = bu.Token_Deposit_Timeout_in_hours__c;
                    building2.Project = bu.Project__c;
                    building2.Rera_Inspection_Date = bu.Rera_Inspection_Date__c != null ? String.valueOf(bu.Rera_Inspection_Date__c) : '';
                    building2.Property_Height = bu.Property_Height__c;
                    building2.Completion = bu.Completion__c;
                    building2.Marketing_Description = bu.Marketing_Description__c;
                    building2.Marketing_Status = bu.Marketing_Project_Status__c;
                    building2.Marketing_EOI_Date = bu.Marketing_EOI_Date__c != null ? String.valueOf(bu.Marketing_EOI_Date__c) : '';
                    building2.Marketing_Typology = bu.Marketing_Typology__c;
                    building2.Marketing_View = bu.Marketing_View__c;
                    building2.Marketing_EOI_Flag = bu.Marketing_EOI_Flag__c != null && bu.Marketing_EOI_Flag__c ? 'Yes' : 'No';
                    building2.Near_by_15min = bu.Near_by_15_min__c;
                    building2.Near_by_30min = bu.Near_by_30_min__c;
                    building2.Near_by_60min = bu.Near_by_60_min__c;
                    building2.Google_Location_Map = bu.Google_Location_Map__c;
                    building2.Marketing_Min_Price = String.valueOf(bu.Marketing_Min_Price__c);
                    building2.Marketing_Max_Price = String.valueOf(bu.Marketing_Max_Price__c);
                    building2.Marketing_Min_Area = String.valueOf(bu.Marketing_Min_Area__c);
                    building2.Marketing_Max_Area = String.valueOf(bu.Marketing_Max_Area__c);
                    building2.documentDetails = documentMap.get(bu.Id);
                    listData2.add(building2);
                }
            }
            returnResponse.buildingsDetails2 = listData2;
            if(!listData2.isEmpty()) returnResponse.setSuccessResponse(listData2, 'Success');
        }catch(Exception e){
            returnResponse.setErrorResponse(e);
        }
        return returnResponse;
    }


    public static ResponseWrapper getPaymentPlansFromBuildings(){
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<PaymentPlanWrapper> listData = new List<PaymentPlanWrapper>();
        RestRequest req = RestContext.request;
        String recordId = req.params.get('id');

        try {
            String query = 'SELECT Id, Name, Marketing_Name__c, Show_on_App__c, Active__c, Status__c, Building__c, Building__r.Project__c, Start_Date__c, End_Date__c, Marketing_Description__c, '
                + '(SELECT Id, Total_Discount_Percent__c FROM Eligible_Discounts__r WHERE RecordType.DeveloperName = \'Standard_Discounts\' LIMIT 1) '
                + 'FROM Payment_Plan__c '
                + 'WHERE Building__c = \'' + String.escapeSingleQuotes(recordId) + '\' '
                + 'AND Active__c = true '
                + 'AND Show_on_App__c = true ' //Added by Debayan 14/08/2025
                + 'AND Start_Date__c <= TODAY AND End_Date__c >= TODAY';

            List<Payment_Plan__c> paymentPlans = Database.query(query);

            for (Payment_Plan__c plan : paymentPlans){
                PaymentPlanWrapper wrapper = new PaymentPlanWrapper();
                wrapper.Payment_Plan_Id = plan.Id;
                wrapper.Marketing_Name = plan.Marketing_Name__c;
                wrapper.PlanName = plan.Name;
                wrapper.Project_Id = plan.Building__r.Project__c;
                wrapper.Status = plan.Status__c;
                wrapper.Marketing_Description = plan.Marketing_Description__c;
                if (!plan.Eligible_Discounts__r.isEmpty()) {
                    wrapper.Total_Discount_Percent = plan.Eligible_Discounts__r[0].Total_Discount_Percent__c;
                }
                listData.add(wrapper);
            }
            returnResponse.paymentPlanDetails = listData;
            returnResponse.setSuccessResponse(listData, 'Success');
        } catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }
        return returnResponse;
    }

    public static ResponseWrapper getPaymentSchedules(){
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<PaymentScheduleWrapper> listData = new List<PaymentScheduleWrapper>();
        RestRequest req = RestContext.request;
        String recordId = req.params.get('id');
        try{
            String query = 'Select Id,Name,Payment_Plan__c,Percent__c,Installment__c,Discount__c,Due_Type__c From Payment_Schedule__c Where Payment_Plan__c =:recordId ';

            List<Payment_Schedule__c> paymentSchedulesList = Database.query(query);

            if(!paymentSchedulesList.isEmpty()){
                for(Payment_Schedule__c ps: paymentSchedulesList){
                    PaymentScheduleWrapper wrapper = new PaymentScheduleWrapper();
                    wrapper.PaymentSchedule_Id = ps.Id;
                    wrapper.PaymentScheduleName = ps.Name;
                    wrapper.PaymentPlan_Id = ps.Payment_Plan__c ;
                    wrapper.Percent = String.valueOf(ps.Percent__c);
                    wrapper.Installment = String.valueOf(ps.Installment__c);
                    wrapper.Discount = String.valueOf(ps.Discount__c);
                    wrapper.Due_Type = ps.Due_Type__c;
                    listData.add(wrapper);
                }
            }
            returnResponse.paymentSchedules = listData;
            returnResponse.setSuccessResponse(listData, 'Success');
        }catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }
        return returnResponse;
    }

    public static ResponseWrapper getBuildings(){

        ResponseWrapper returnResponse = new ResponseWrapper();
        List<buildingsInfoWrapper> listData = new List<buildingsInfoWrapper>();
        List<buildingsInfoWrapper2> listData2 = new List<buildingsInfoWrapper2>();
        RestRequest req = RestContext.request;
        String recordId = req.params.get('id');
        String query;

        try {
            query = 'SELECT Id,Name, Marketing_Name__c, OwnerId, Account_IBAN__c, Address__c, Building_Code__c, Completion_Date__c, '
                +'Construction_Status__c, End_Date__c, Marketing_Anticipated_Completion_Date__c, Estimated_Handover_Date__c, '
                +'Handover_Date__c, Start_Date__c, Token_Deposit_Timeout_in_hours__c, Project__c, Rera_Inspection_Date__c, '
                +'Property_Height__c, Completion__c, Bank_Account_Name__c, Bank_Account_Number__c, Bank_Branch__c, '
                +'Bank_Name__c, Building_Name_Arabic__c, Down_Payment_Timeout_in_days__c, Swift_Code__c, Tenure__c, '
                +'Marketing_Description__c,Marketing_Project_Status__c,Marketing_EOI_Date__c,Marketing_Typology__c,Marketing_View__c,Marketing_EOI_Flag__c,'
                +'Near_by_15_min__c,Near_by_30_min__c,Near_by_60_min__c,Google_Location_Map__c,Marketing_Min_Price__c,Marketing_Max_Price__c,Marketing_Min_Area__c,'
                +'Marketing_Max_Area__c,Ownership_Type__c, Permitted_Use__c FROM Building__c ';

            if(!String.isEmpty(recordId)){
                query += ' WHERE Id =: recordId ';
            }
            List<Building__c> buildingsList = Database.query(query);
            Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> documentMap = getMarketingDocuments(new Map<Id,Building__c>(buildingsList).keySet());
            for(Building__c bu : buildingsList){
                buildingsInfoWrapper building = new buildingsInfoWrapper();
                building.Building_Id = bu.Id;
                building.Building_Owner = bu.OwnerId;
                building.Building_Name = bu.Name;
                building.Account_IBAN = bu.Account_IBAN__c;
                building.Address = bu.Address__c;
                building.Building_Code = bu.Building_Code__c;
                building.Completion_Date = bu.Completion_Date__c != null ? String.valueOf(bu.Completion_Date__c) : '';
                building.Construction_Status = bu.Construction_Status__c;
                building.End_Date = bu.End_Date__c != null ? String.valueOf(bu.End_Date__c) : '';
                building.Estimated_Completion_Date = bu.Marketing_Anticipated_Completion_Date__c != null ? String.valueOf(bu.Marketing_Anticipated_Completion_Date__c) : '';
                building.Estimated_Handover_Date = bu.Estimated_Handover_Date__c != null ? String.valueOf(bu.Estimated_Handover_Date__c) : '';
                building.Handover_Date = bu.Handover_Date__c != null ? String.valueOf(bu.Handover_Date__c) : '';
                building.Start_Date = bu.Start_Date__c != null ? String.valueOf(bu.Start_Date__c) : '';
                building.Token_Deposit_Timeout_in_hours = bu.Token_Deposit_Timeout_in_hours__c;
                building.Project = bu.Project__c;
                building.Rera_Inspection_Date = bu.Rera_Inspection_Date__c != null ? String.valueOf(bu.Rera_Inspection_Date__c) : '';
                building.Property_Height = bu.Property_Height__c;
                building.Completion = bu.Completion__c;
                building.Bank_Account_Name = bu.Bank_Account_Name__c;
                building.Bank_Account_Number = bu.Bank_Account_Number__c;
                building.Bank_Branch = bu.Bank_Branch__c;
                building.Bank_Name = bu.Bank_Name__c;
                building.Building_Name_Arabic = bu.Building_Name_Arabic__c;
                building.Down_Payment_Timeout_in_days = bu.Down_Payment_Timeout_in_days__c;
                building.Swift_Code = bu.Swift_Code__c;
                building.Tenure = bu.Tenure__c;
                building.Ownership_Type = bu.Ownership_Type__c;
                building.Permitted_Use = bu.Permitted_Use__c;
                building.Bank_Account_Name = bu.Bank_Account_Name__c;
                building.Bank_Account_Number = bu.Bank_Account_Number__c;
                building.Bank_Branch = bu.Bank_Branch__c;
                building.Bank_Name = bu.Bank_Name__c;
                building.Building_Name_Arabic = bu.Building_Name_Arabic__c;
                building.Down_Payment_Timeout_in_days = bu.Down_Payment_Timeout_in_days__c;
                building.Swift_Code = bu.Swift_Code__c;
                building.Tenure = bu.Tenure__c;
                building.Ownership_Type = bu.Ownership_Type__c;
                building.Permitted_Use = bu.Permitted_Use__c;
                //Markeing Fields
                building.Marketing_Description = bu.Marketing_Description__c;
                building.Marketing_Status = bu.Marketing_Project_Status__c;
                building.Marketing_EOI_Date = bu.Marketing_EOI_Date__c != null ? String.valueOf(bu.Marketing_EOI_Date__c) : '';
                building.Marketing_Typology = bu.Marketing_Typology__c;
                building.Marketing_View = bu.Marketing_View__c;
                building.Marketing_EOI_Flag = bu.Marketing_EOI_Flag__c != null && bu.Marketing_EOI_Flag__c ? 'Yes' : 'No';
                building.Near_by_15min = bu.Near_by_15_min__c;
                building.Near_by_30min = bu.Near_by_30_min__c;
                building.Near_by_60min = bu.Near_by_60_min__c;
                building.Google_Location_Map = bu.Google_Location_Map__c;
                building.Marketing_Min_Price = String.valueOf(bu.Marketing_Min_Price__c);
                building.Marketing_Max_Price = String.valueOf(bu.Marketing_Max_Price__c);
                building.Marketing_Min_Area = String.valueOf(bu.Marketing_Min_Area__c);
                building.Marketing_Max_Area = String.valueOf(bu.Marketing_Max_Area__c);
                building.documentDetails = documentMap.get(bu.Id);
                listData.add(building);
            }
            returnResponse.buildingsDetails = listData;

            if(!listData.isEmpty()){
                returnResponse.setSuccessResponse(listData, 'Success');
            }else if(!listData2.isEmpty()){
                returnResponse.setSuccessResponse(listData2, 'Success');
            }

        } catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }
        return returnResponse;
    }

    public static ResponseWrapper getSalesBookings(Integer pageNum, Integer limitToPage) {
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<salesBookingInfoWrapper> listData = new List<salesBookingInfoWrapper>();

        RestRequest req = RestContext.request;
        String recordId = req.params.get('id');
        String email = req.params.get('email');
        String role = req.params.get('role');

        integer totalPages;

       	try {
            String baseQuery = 'FROM Sales_Booking__c';
            List<String> whereConditions = new List<String>();

            if (!String.isEmpty(recordId)) {
                whereConditions.add('Id = :recordId');
            }

            List<String> agencyFilters = new List<String>();
            if (!String.isBlank(email)) {
                if(role?.toLowerCase() == 'owner') { // added by Manju
                    whereConditions.add('Agency__r.Company_Email__c = :email');
                }else{
                   whereConditions.add('Created_By_App_Email__c = :email');
                }
            }

            if (!whereConditions.isEmpty()) {
                baseQuery += ' WHERE ' + String.join(whereConditions, ' AND ');
            }
            String countQuery = 'SELECT COUNT() ' + baseQuery;
            Integer totalRecords = Database.countQuery(countQuery);
            returnResponse.TotalRecords = totalRecords;

            String query = 'Select Id, List_of_Units__c, Name__c, Sales_Executive_1__c,Head_of_Sales__c,Sales_Manager_2__c,Deal_Status__c, URRF_Sent_For_Signature__c, KYC_Done__c, KYC_Approval_Status__c, Token_Acknowledgement__c, SPA_Send_To_buyer__c, SPA_Execution_Date__c, Due_Date_For_URRF_sign__c, Oqood_Status__c, OQOOD_Paid__c, DP_OK__c, URRF_Signed__c, SPA_Status__c, total_Token_Amount_Paid_Number__c ,(select Id,Name from Customer_Units__r),(Select id from buyers__r),Deal_Submission_Date__c, Project__c,Created_By_App_Email__c, Project__r.Name, Total_Booking_Amount__c, Lead__c, Lead__r.Name, '
                + 'Country__c, Email__c, Mobile__c, Sales_Manager__c, Sales_Manager__r.Name,Sales_Executive_1__r.Name,Head_of_Sales__r.Name,Sales_Manager_2__r.Name, Campaign_Name__c, Deal_Comments__c, EOI__c, EOI__r.Name, CreatedDate, '
                + 'Is_Downpayment_Extended_Already__c, SPA_Verified__c, DP_Due_Date__c, Token_deposit_due_date__c, Doc_OK__c, SPA_Generated__c, SPA_Signed_By_Buyer__c, Agency__c, Agency__r.Name ' + baseQuery;

            query += ' ORDER BY CreatedDate DESC';

            if (limitToPage != null) {
                if (pageNum == null || pageNum <= 0) {
                    pageNum = 1;
                }
                Integer offsetValue = (pageNum - 1) * limitToPage;
                query += ' LIMIT ' + String.valueOf(limitToPage) + ' OFFSET ' + String.valueOf(offsetValue);
            } else {
                query += ' ';
            }

            List<Sales_Booking__c> bookingList = Database.query(query);

            Set<Id> leadIds = new Set<Id>();
            Set<Id> bookingIdsWithoutLead = new Set<Id>();

            for (Sales_Booking__c sb : bookingList) {
                if (sb.Lead__c != null) {
                    leadIds.add(sb.Lead__c);
                } else {
                    // Track Sales Bookings without Lead to fetch Buyers later
                    bookingIdsWithoutLead.add(sb.Id);
                }
            }

            Map<Id, Lead> leadMap = new Map<Id, Lead>();
            if (!leadIds.isEmpty()) {
                leadMap = new Map<Id, Lead>([SELECT Id, Email, MobilePhone FROM Lead WHERE Id IN :leadIds]);
            }

            // Map to store primary buyers for each Sales Booking
            Map<Id, Buyer__c> primaryBuyerMap = new Map<Id, Buyer__c>();

            // Only query Buyers if there are Sales Bookings without Leads
            if (!bookingIdsWithoutLead.isEmpty()) {
                // Query Buyers related to Sales Bookings without Leads
                for (Buyer__c buyer : [SELECT Id, Name, Email__c, Mobile__c, Sales_Booking__c, Primary_Party__c
                                       FROM Buyer__c
                                       WHERE Sales_Booking__c IN :bookingIdsWithoutLead
                                       AND Primary_Party__c = true]) {
                                           // Store primary buyer for each Sales Booking
                                           primaryBuyerMap.put(buyer.Sales_Booking__c, buyer);
                                       }
            }

            Map<Id, List<CustomDataForBrokerAPI.commissionWrapper>> commissionMap = getCommissionDetaisl(new Map<Id, Sales_Booking__c>(bookingList).keySet());
            Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> documentsMap = getSalesbookingDocuments(new Map<Id, Sales_Booking__c>(bookingList).keySet());

            if (!bookingList.isEmpty()) {
                Map<String, Agency_Employee__c> getRepresentativeMap = getRepresentativeMap(bookingList);// added by Manju
                for (Sales_Booking__c sb : bookingList) {
                    salesBookingInfoWrapper booking = new salesBookingInfoWrapper();
                    booking.Booking_Id = sb.Id;
                    booking.Sales_Id = sb.Name__c;
                    //below fields added by Debayan 24 07
                    booking.Deal_Status = sb.Deal_Status__c;
                    booking.urrfSent = sb.URRF_Sent_For_Signature__c;
                    booking.urrfSigned = sb.URRF_Signed__c;
                    booking.urrfDueDate = sb.Due_Date_For_URRF_sign__c;
                    booking.kycDone = sb.KYC_Done__c;
                    booking.kycApprovalStatus = sb.KYC_Approval_Status__c;
                    booking.tokenDone = sb.Token_Acknowledgement__c;
                    booking.tokenDueDate = sb.Token_deposit_due_date__c;
                    booking.Sales_Exec1 = sb.Sales_Executive_1__r.Name;
                    booking.Sales_Manager = sb.Sales_Manager__r.Name;
                    booking.Sales_Head = sb.Head_of_Sales__r.Name;
                    booking.Sales_Manager2 = sb.Sales_Manager_2__r.Name;
                    booking.spaSent = sb.SPA_Send_To_buyer__c;
                    booking.spaSigned = sb.SPA_Signed_By_Buyer__c;
                    booking.spaExecutionDate = sb.SPA_Execution_Date__c;
                    booking.oqoodStatus = sb.Oqood_Status__c;
                    booking.oqoodPaid = sb.OQOOD_Paid__c;
                    booking.SPA_Status = sb.SPA_Status__c;
                    booking.Unit_Name = sb.List_of_Units__c;
                    List<Id> unitIds = new List<Id>();
                    List<String> unitNames = new List<String>();
                    if(sb.Customer_Units__r != null && !sb.Customer_Units__r.isEmpty()) {
                        for (Customer_Unit__c unit : (List<Customer_Unit__c>)sb.Customer_Units__r) {
                            unitIds.add(unit.Id);
                            unitNames.add(unit.Name);
                        }
                    }
                    booking.totalBuyersCount = !sb.buyers__r.isEmpty() && sb.buyers__r.size() > 0 ? sb.buyers__r.size() : 0;// Added by Manju
                    booking.unitIds = unitIds;
                    booking.unitNames = unitNames;
                    booking.Booking_Date = sb.Deal_Submission_Date__c != null ? String.valueOf(sb.Deal_Submission_Date__c) : '';
                    booking.Project = sb.Project__c != null ? String.valueOf(sb.Project__r.Name) : '';
                    booking.Booking_Price = sb.total_Token_Amount_Paid_Number__c;
                    booking.Agency_Name = sb.Agency__c != null ? String.valueOf(sb.Agency__r.Name) : '';
                    booking.SPA_Generated = sb.SPA_Generated__c != null && sb.SPA_Generated__c ? 'Yes' : 'No';
                    booking.SPA_Verified = sb.SPA_Verified__c != null && sb.SPA_Verified__c ? 'Yes' : 'No';
                    booking.Is_Downpayment_Extended_Already = sb.DP_OK__c != null && sb.DP_OK__c ? 'Yes' : 'No';
                    booking.dpDueDate = sb.DP_Due_Date__c;
                    booking.Country = sb.Country__c;
                    booking.Sales_Manager = sb.Sales_Manager__c != null ? String.valueOf(sb.Sales_Manager__r.Name) : '';
                    booking.Campaign = sb.Campaign_Name__c;
                    booking.Noted = sb.Deal_Comments__c;
                    booking.EOI = sb.EOI__c != null ? String.valueOf(sb.EOI__r.Name) : '';
                    booking.Created_Date = sb.CreatedDate.format('yyyy-MM-dd');
                    booking.CommissionDetails = commissionMap.get(sb.Id);
                    booking.DocumentDetails = documentsMap.get(sb.Id);

                    // Logic for Customer details - Lead or Buyer
                    if (sb.Lead__c != null && leadMap.containsKey(sb.Lead__c)) {
                        // If Lead exists, use Lead details
                        Lead lead = leadMap.get(sb.Lead__c);
                        booking.Customer_Name = sb.Lead__r.Name;
                        booking.Email = lead.Email;
                        booking.Mobile_Number = lead.MobilePhone;
                        booking.Lead_Source = sb.Lead__r.Name;
                    } else if (sb.Lead__c == null && primaryBuyerMap.containsKey(sb.Id)) {
                        // If Lead is null and a primary Buyer exists, use Buyer details
                        Buyer__c primaryBuyer = primaryBuyerMap.get(sb.Id);
                        booking.Customer_Name = primaryBuyer.Name;
                        booking.Email = primaryBuyer.Email__c;
                        booking.Mobile_Number = primaryBuyer.Mobile__c;
                        booking.Lead_Source = 'Primary Buyer';
                    } else {
                        // Fallback to Sales_Booking__c fields
                        booking.Customer_Name = '';
                        booking.Email = sb.Email__c;
                        booking.Mobile_Number = sb.Mobile__c;
                        booking.Lead_Source = '';
                    }

                    if(!String.isEmpty(sb.Created_By_App_Email__c) && getRepresentativeMap.containsKey(sb.Created_By_App_Email__c)) {// Added by Manju
                        booking.Agent_FirstName = getRepresentativeMap.get(sb.Created_By_App_Email__c)?.First_Name__c;
                        booking.Agent_LastName = getRepresentativeMap.get(sb.Created_By_App_Email__c)?.Last_Name__c;
                    }

                    listData.add(booking);
                }
            }

            if (!listData.isEmpty()) {
                if (limitToPage != null && pageNum != null) {
                    totalPages = (Integer)Math.ceil((Decimal)totalRecords / limitToPage);
                    returnResponse.setSuccessResponse(listData, 'Success', pageNum, limitToPage, totalPages, totalRecords);
                } else {
                    returnResponse.setSuccessResponse(listData, 'Success');
                }
            } else {
                if (limitToPage != null && pageNum != null) {
                    totalPages = (Integer)Math.ceil((Decimal)totalRecords / limitToPage);
                    returnResponse.setSuccessResponse(new List<salesBookingInfoWrapper>(), 'No records found', pageNum, limitToPage, totalPages, totalRecords);
                } else {
                    returnResponse.setSuccessResponse(new List<salesBookingInfoWrapper>(), 'No records found');
                }
            }
        } catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }

        return returnResponse;
    }

    // Added by Manju
    public static Map<String, Agency_Employee__c> getRepresentativeMap(List<Sales_Booking__c> bookingList) {
        Set<String> emailIds = new Set<String>();
        Map<String, Agency_Employee__c> mapOfEmailAndAgents = new Map<String, Agency_Employee__c>();
        for(Sales_Booking__c sb : bookingList) {
            if(!String.isEmpty(sb.Created_By_App_Email__c)) {
                emailIds.add(sb.Created_By_App_Email__c);
            }
        }

        if(!emailIds.isEmpty()) {
            for(Agency_Employee__c agent: [SELECT Id,First_Name__c,Last_Name__c ,Signatory_Email__c FROM Agency_Employee__c WHERE Signatory_Email__c IN: emailIds]) {
                if(!mapOfEmailAndAgents.containsKey(agent.Signatory_Email__c)) {
                    mapOfEmailAndAgents.put(agent.Signatory_Email__c, agent);
                }
            }
        }
        return mapOfEmailAndAgents;
    }


    public static ResponseWrapper getPropertyConsultants(){
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<UserInfoWrapper> listData = new List<UserInfoWrapper>();

        try {
            String query = 'SELECT Id, Name FROM User WHERE IsActive = TRUE AND Profile.Name = \'Property Consultant\'';

            List<User> userList = Database.query(query);
            returnResponse.TotalRecords = userList.size();

            if(!userList.isEmpty()){
                for (User usr : userList) {
                    UserInfoWrapper userInfo = new UserInfoWrapper();
                    userInfo.value = usr.Id;
                    userInfo.label = usr.Name;

                    listData.add(userInfo);
                }
            }
            if(!listData.isEmpty()) returnResponse.setSuccessResponse(listData, 'Success');
        } catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }
        return returnResponse;
    }

    //Updtaed by Sujata to add documnent details on Commission Details
    public static Map<Id, List<CustomDataForBrokerAPI.commissionWrapper>> getCommissionDetaisl(Set<Id> salesBookingIds) {
        Map<Id, List<CustomDataForBrokerAPI.commissionWrapper>> commissionMap = new Map<Id, List<CustomDataForBrokerAPI.commissionWrapper>>();
        Map<Id, List<CustomDataForBrokerAPI.DocumentDetailWrapper>> docMap = new Map<Id, List<CustomDataForBrokerAPI.DocumentDetailWrapper>>();

        List<Commission_Detail__c> commissionList = [SELECT Id, Name, Status__c, ReUpload_Doc_Needed__c,Commission_Category__c, Re_Upload_reason__c, Limit_Visibility_by_Owner__c, Customer_Unit__c, Customer_Unit__r.Name,Type__c, Broker_Commission__c, SD_Commission__c, SM_Commission__c, Total_Broker_Commission_Amount__c,Broker_Commission_Percent__c,
                                                     Commission_Amount__c, Is_Broker_Sale__c,Sales_Admin_Amount__c, VP_of_Sales_Amount__c, Deal_Date__c,Sales_Booking__c, Sales_Booking__r.Name, Agency__r.Name, Agency__c,VAT_Amount__c, VAT_Percentage__c,
                                                     Payment_Status__c, Agency_Commission__c,Approval_Status__c, Unregistered_Agency__c, (SELECT Id FROM ContentDocumentLinks)
                                                     FROM Commission_Detail__c
                                                     WHERE Sales_Booking__c IN :salesBookingIds
                                                    ];

        Set<Id> commissionIds = new Set<Id>();
        for (Commission_Detail__c cmd : commissionList) {
            commissionIds.add(cmd.Id);
        }
        if (commissionIds.isEmpty()) {
            return commissionMap;
        }
        List<ContentDocumentLink> cdlList = [SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId IN :commissionIds];

        Set<Id> documentIds = new Set<Id>();
        Map<Id, List<Id>> commissionToDocMap = new Map<Id, List<Id>>();

        for (ContentDocumentLink cdl : cdlList) {
            if (!commissionToDocMap.containsKey(cdl.LinkedEntityId)) {
                commissionToDocMap.put(cdl.LinkedEntityId, new List<Id>());
            }
            commissionToDocMap.get(cdl.LinkedEntityId).add(cdl.ContentDocumentId);
            documentIds.add(cdl.ContentDocumentId);
        }

        Map<Id, ContentVersion> documentVersionMap = new Map<Id, ContentVersion>();
        for (ContentVersion cv : [SELECT ContentDocumentId, Title, FileType, FileExtension, ContentSize, Id, Document_Type__c FROM ContentVersion
                                  WHERE ContentDocumentId IN :documentIds AND IsLatest = true
                                 ]) {
                                     documentVersionMap.put(cv.ContentDocumentId, cv);
                                 }

        for (Id commissionId : commissionToDocMap.keySet()) {
            List<CustomDataForBrokerAPI.DocumentDetailWrapper> docWrappers = new List<CustomDataForBrokerAPI.DocumentDetailWrapper>();
            for (Id docId : commissionToDocMap.get(commissionId)) {
                if (documentVersionMap.containsKey(docId)) {
                    ContentVersion cv = documentVersionMap.get(docId);
                    CustomDataForBrokerAPI.DocumentDetailWrapper doc = new CustomDataForBrokerAPI.DocumentDetailWrapper();
                    doc.Document_Id = docId;
                    doc.Document_Name = cv.Title + '.' + cv.FileExtension;
                    doc.Document_Type = cv.Document_Type__c;
                    doc.Size_in_Bytes = cv.ContentSize;
                    docWrappers.add(doc);
                }
            }
            docMap.put(commissionId, docWrappers);
        }

        for (Commission_Detail__c cmd : commissionList) {
            CustomDataForBrokerAPI.commissionWrapper wrapper = new CustomDataForBrokerAPI.commissionWrapper();
            wrapper.CommissionId = cmd.Id;
            wrapper.Unit_Id = cmd.Customer_Unit__c;
            wrapper.Unit_Name = cmd.Customer_Unit__r.Name;
            wrapper.Sale_Type = cmd.Type__c;
            wrapper.Doc_Reupload_Flag = cmd.ReUpload_Doc_Needed__c;
            wrapper.commission_number = cmd.Name;
            wrapper.Limit_Commission_Visibility_Individual = cmd.Limit_Visibility_by_Owner__c;
            wrapper.Doc_Reupload_Reason = cmd.Re_Upload_reason__c;
            wrapper.Commission_Category = cmd.Commission_Category__c;
            wrapper.Document_Available = (!cmd.ContentDocumentLinks.isEmpty() && cmd.ContentDocumentLinks.size()>0)  ? true : false;
            wrapper.Broker_Commission_Amount = cmd.Total_Broker_Commission_Amount__c;
            wrapper.Broker_Commission_Percent = cmd.Broker_Commission_Percent__c;
            wrapper.VAT_Amount = cmd.VAT_Amount__c;
            wrapper.VAT_Percentage = cmd.VAT_Percentage__c;
            wrapper.Broker_Commission = String.valueOf(cmd.Broker_Commission__c);
            wrapper.SD_Commission = String.valueOf(cmd.SD_Commission__c);
            wrapper.SM_Commission = String.valueOf(cmd.SM_Commission__c);
            wrapper.Commission_Amount = String.valueOf(cmd.Commission_Amount__c);
            wrapper.Approval_Status = cmd.Approval_Status__c;
            wrapper.Status = cmd.Status__c;
            wrapper.Payment_Status = cmd.Payment_Status__c;
            wrapper.Is_Broker_Sale = cmd.Is_Broker_Sale__c != null && cmd.Is_Broker_Sale__c ? 'Yes' : 'No';
            wrapper.Sales_Booking_Id = cmd.Sales_Booking__c;
            wrapper.Sales_Admin_Amount = String.valueOf(cmd.Sales_Admin_Amount__c);
            wrapper.VP_of_Sales_Amount = String.valueOf(cmd.VP_of_Sales_Amount__c);
            wrapper.Agency_Commission = String.valueOf(cmd.Agency_Commission__c);
            wrapper.Agent_Name = cmd.Agency__r != null ? cmd.Agency__r.Name : null;
            wrapper.Unregistered_Agency = cmd.Unregistered_Agency__c;
            wrapper.Date_Of_Booking = cmd.Deal_Date__c != null ? String.valueOf(cmd.Deal_Date__c) : '';
            wrapper.DocumentDetails = docMap.containsKey(cmd.Id) ? docMap.get(cmd.Id) : new List<CustomDataForBrokerAPI.DocumentDetailWrapper>();

            if (!commissionMap.containsKey(cmd.Sales_Booking__c)) {
                commissionMap.put(cmd.Sales_Booking__c, new List<CustomDataForBrokerAPI.commissionWrapper>());
            }
            commissionMap.get(cmd.Sales_Booking__c).add(wrapper);
        }

        return commissionMap;
    }


    public static Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> getMarketingDocuments(Set<Id> parentId){

        Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> documentsMap = new Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>>();

        if(!parentId.isEmpty()){
            List<Marketing_Document__c> marketingDocList = [SELECT Id, Name, Document_Type__c, Document_URL__c,Document_URL_2__c,Document_URL_3__c,Document_URL_4__c,Document_URL_5__c, Project_Name__c,Building__c,Inventory__c FROM Marketing_Document__c WHERE Project_Name__c IN :parentId OR Building__c IN :parentId OR Inventory__c IN: parentId];
            for (Marketing_Document__c md : marketingDocList) {

                Id key;
                if (parentId.contains(md.Project_Name__c)) {
                    key = md.Project_Name__c;
                } else if (parentId.contains(md.Building__c)) {
                    key = md.Building__c;
                } else if (parentId.contains(md.Inventory__c)) {
                    key = md.Inventory__c;
                } else {
                    continue;
                }
                CustomDataForBrokerAPI.MarketingDocuments wrapper = new CustomDataForBrokerAPI.MarketingDocuments();
                wrapper.Document_Name = md.Name;
                wrapper.Document_Type = md.Document_Type__c;
                if (String.isNotBlank(md.Document_URL__c)) {
                    wrapper.Document_URLs.add(md.Document_URL__c);
                }
                if (String.isNotBlank(md.Document_URL_2__c)) {
                    wrapper.Document_URLs.add(md.Document_URL_2__c);
                }
                if(String.isNotBlank(md.Document_URL_3__c)) {
                    wrapper.Document_URLs.add(md.Document_URL_3__c);
                }
                if(String.isNotBlank(md.Document_URL_4__c)) {
                    wrapper.Document_URLs.add(md.Document_URL_4__c);
                }
                if (String.isNotBlank(md.Document_URL_5__c)) {
                    wrapper.Document_URLs.add(md.Document_URL_5__c);
                }
                wrapper.Project_Name  = key;

                if(!documentsMap.containsKey(key)){
                    documentsMap.put(key, new List<CustomDataForBrokerAPI.MarketingDocuments>());
                }
                documentsMap.get(key).add(wrapper);
            }
        }
        return documentsMap;
    }

    // get All Amenities available on Project level and send it to ProjectAPI
    public static Map<Id, List<CustomDataForBrokerAPI.AmenitiesWrapper>> getAmenities(Set<Id> projectId){

        Map<Id, List<CustomDataForBrokerAPI.AmenitiesWrapper>> amenitiesMap = new Map<Id, List<CustomDataForBrokerAPI.AmenitiesWrapper>>();

        if(!projectId.isEmpty()){
            for (Amenity__c amenity : [SELECT Id, Name__c, Is_Active__c, Project__c, Building__c, Inventory__c FROM Amenity__c WHERE Project__c IN :projectId AND Is_Active__c = true]){
                CustomDataForBrokerAPI.AmenitiesWrapper wrapper = new CustomDataForBrokerAPI.AmenitiesWrapper();
                wrapper.Amenity_Id = amenity.Id;
                wrapper.Amenity_Name = amenity.Name__c;
                wrapper.isActive = amenity.Is_Active__c != null && amenity.Is_Active__c ? 'Yes' : 'No';
                wrapper.Project_Id = amenity.Project__c;
                wrapper.Building_Id = amenity.Building__c;
                wrapper.Inventory_Id = amenity.Inventory__c;

                if(!amenitiesMap.containsKey(amenity.Project__c)){
                    amenitiesMap.put(amenity.Project__c, new List<CustomDataForBrokerAPI.AmenitiesWrapper>());
                }
                amenitiesMap.get(amenity.Project__c).add(wrapper);
            }
        }
        return amenitiesMap;
    }
    public static Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> getSalesbookingDocuments(Set<Id> salesbookingId) {
        Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> documentsMap = new Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>>();

        try {
            // Early return if no valid IDs
            if(salesbookingId == null || salesbookingId.isEmpty()) {
                return documentsMap;
            }

            // Query ContentDocumentLinks
            List<ContentDocumentLink> documentLinks = [
                SELECT ContentDocumentId, LinkedEntityId
                FROM ContentDocumentLink
                WHERE LinkedEntityId IN :salesbookingId
            ];

            if(documentLinks.isEmpty()) {
                return documentsMap;
            }

            // Map to store LinkedEntityId to ContentDocumentIds
            Map<Id, List<Id>> salesBookingToDocumentMap = new Map<Id, List<Id>>();
            Set<Id> contentDocumentIds = new Set<Id>();

            for(ContentDocumentLink link : documentLinks) {
                if(!salesBookingToDocumentMap.containsKey(link.LinkedEntityId)) {
                    salesBookingToDocumentMap.put(link.LinkedEntityId, new List<Id>());
                }
                salesBookingToDocumentMap.get(link.LinkedEntityId).add(link.ContentDocumentId);
                contentDocumentIds.add(link.ContentDocumentId);
            }

            // Query ContentVersions
            List<ContentVersion> versions = [
                SELECT Id, Title, FileType, ContentDocumentId, ContentSize
                FROM ContentVersion
                WHERE ContentDocumentId IN :contentDocumentIds AND IsLatest = true
            ];

            // Map ContentDocumentId to ContentVersion
            Map<Id, ContentVersion> documentVersionMap = new Map<Id, ContentVersion>();
            for(ContentVersion version : versions) {
                documentVersionMap.put(version.ContentDocumentId, version);
            }

            // Build the final result map
            String baseUrl = System.URL.getOrgDomainUrl().toExternalForm();

            for(Id bookingId : salesBookingToDocumentMap.keySet()) {
                List<Id> docIds = salesBookingToDocumentMap.get(bookingId);

                for(Id docId : docIds) {
                    ContentVersion version = documentVersionMap.get(docId);

                    if(version != null) {
                        CustomDataForBrokerAPI.MarketingDocuments wrapper = new CustomDataForBrokerAPI.MarketingDocuments();
                        wrapper.Document_Id = version.Id;
                        wrapper.Document_Name = version.Title;
                        wrapper.Document_Type = version.FileType;

                        // Create URL
                        String url = baseUrl + '/sfc/servlet.shepherd/document/download/' + docId;
                        if(String.isNotBlank(version.FileType)) {
                            url += '.' + version.FileType;
                        }

                        // Set both properties
                        wrapper.Document_URL = url;
                        wrapper.Document_URLs.add(url);

                        wrapper.Size_in_Bytes = version.ContentSize;
                        wrapper.SalesBooking_Id = bookingId;

                        if(!documentsMap.containsKey(bookingId)) {
                            documentsMap.put(bookingId, new List<CustomDataForBrokerAPI.MarketingDocuments>());
                        }
                        documentsMap.get(bookingId).add(wrapper);
                    }
                }
            }

        } catch(Exception e) {
            Logger.createLog('EXCEPTION', null, e, null, null, 'Failure', null);
        }

        return documentsMap;
    }
    //Added by Sujata
    global static ResponseWrapper getDocumentBlob() {
        ResponseWrapper response = new ResponseWrapper();

        String documentId = RestContext.request.params.get('documentId');
        if (String.isBlank(documentId)) {
            response.isSuccess = false;
            response.statusCode = 400;
            response.message = 'Missing required parameter: documentId';
            return response;
        }

        try {
            ContentVersion cv = [SELECT Id, Title, FileType, VersionData
                                 FROM ContentVersion WHERE Id = :documentId LIMIT 1];

            DocumentWrapper doc = new DocumentWrapper();
            doc.contentVersionId = cv.Id;
            doc.fileName = cv.Title;
            doc.fileType = cv.FileType;
            doc.documentBlobBase64 = EncodingUtil.base64Encode(cv.VersionData);

            response.data.add(doc);
            response.isSuccess = true;
            response.statusCode = 200;
            response.message = 'Success';
            response.TotalRecords = 1;


        } catch(QueryException qe) {
            response.isSuccess = false;
            response.statusCode = 404;
            response.message = 'No document found for the provided Id';
        } catch(Exception e) {
            response.isSuccess = false;
            response.statusCode = 500;
            response.message = 'Error: ' + e.getMessage();
        }

        return response;
    }

    global class ResponseWrapper{
        global List<DocumentWrapper> data;//Added By sujata
        global boolean isSuccess;
        global Integer statusCode;
        global String message;
        global Integer TotalRecords;
        global Integer totalPages;
        global Integer limitToPage;
        global Integer pageNumber;
        global List<projectInfoWrapper> projectDetails;
        global List<projectInfoWrapper2> projectDetails2;
        global List<inventoryInfoWrapper> inventoryDetails;
        global List<buildingsInfoWrapper> buildingsDetails;
        global List<buildingsInfoWrapper2> buildingsDetails2;
        global List<salesBookingInfoWrapper> salesBookingDetails;
        global List<UserInfoWrapper> userDetails;
        global List<PaymentPlanWrapper> paymentPlanDetails { get; set; }
        global List<PaymentScheduleWrapper> paymentSchedules;
        global List<CustomerUnitWrapper> customerUnitDetails;
        public Map<String, Object> paginationInfo { get; set; }
        public ResponseWrapper(){
            this.isSuccess = false;
            this.message = '';
            this.statusCode = 400;
            this.TotalRecords = 0;
            this.data = new List<DocumentWrapper>();//Added by Sujata
        }

        public void setSuccessResponse(Object data, String successMessage){
            this.isSuccess = true;
            this.message = successMessage;
            this.statusCode = 200;
            if(data instanceof List<projectInfoWrapper>){
                this.projectDetails = (List<projectInfoWrapper>) data;
                this.TotalRecords = this.projectDetails.size();
            }else if(data instanceof List<projectInfoWrapper2>){
                this.projectDetails2 = (List<projectInfoWrapper2>) data;
                this.TotalRecords = this.projectDetails2.size();
            }else if(data instanceof List<inventoryInfoWrapper>){
                this.inventoryDetails = (List<inventoryInfoWrapper>) data;
                this.TotalRecords = this.inventoryDetails.size();
            }else if(data instanceof List<buildingsInfoWrapper>){
                this.buildingsDetails = (List<buildingsInfoWrapper>) data;
                this.TotalRecords = this.buildingsDetails.size();
            }else if(data instanceof List<buildingsInfoWrapper2>){
                this.buildingsDetails2 = (List<buildingsInfoWrapper2>) data;
                this.TotalRecords = this.buildingsDetails2.size();
            }else if(data instanceof List<salesBookingInfoWrapper>){
                this.salesBookingDetails = (List<salesBookingInfoWrapper>) data;
                this.TotalRecords = this.salesBookingDetails.size();
            }else if(data instanceof List<UserInfoWrapper>){
                this.userDetails = (List<UserInfoWrapper>) data;
                this.TotalRecords = this.userDetails.size();
            }else if(data instanceof List<PaymentPlanWrapper>){
                this.paymentPlanDetails = (List<PaymentPlanWrapper>) data;
                this.TotalRecords = this.paymentPlanDetails.size();
            }else if(data instanceof List<PaymentScheduleWrapper>){
                this.paymentSchedules = (List<PaymentScheduleWrapper>) data;
                this.TotalRecords = this.paymentSchedules.size();
            }else if(data instanceof List<CustomerUnitWrapper>){
                this.customerUnitDetails = (List<CustomerUnitWrapper>) data;
                this.TotalRecords = this.customerUnitDetails.size();
            }
        }

        // Error Response Setter List<PaymentScheduleWrapper> paymentSchedules
        public void setErrorResponse(Exception e){
            this.isSuccess = false;
            this.message = 'Failure: ' + e.getMessage();
            this.statusCode = 400;
            this.TotalRecords = 0;
            Logger.createLog('EXCEPTION', null, e, null, null, 'Failure', null);
        }

        // Response for Service Request Pagination
        public void setSuccessResponse(Object data, String successMessage, Integer pageNumber, Integer limitToPage, Integer totalPages, Integer totalRecords){
            this.isSuccess = true;
            this.message = successMessage;
            this.statusCode = 200;
            this.pageNumber = pageNumber;
            this.limitToPage = limitToPage;
            this.totalPages = totalPages;
            this.totalRecords = totalRecords;

            if(data instanceof List<salesBookingInfoWrapper>){
                this.salesBookingDetails = (List<salesBookingInfoWrapper>) data;
            }

        }
        public String toJson(){
            Map<String, Object> responseMap = new Map<String, Object>();
            responseMap.put('isSuccess', this.isSuccess);
            responseMap.put('message', this.message);
            responseMap.put('statusCode', this.statusCode);
            responseMap.put('TotalRecords', this.TotalRecords);

            // Dynamically add only non-null fields
            if(this.isSuccess != null) responseMap.put('isSuccess', this.isSuccess);
            if(this.message != null) responseMap.put('message', this.message);
            if(this.statusCode != null) responseMap.put('statusCode', this.statusCode);
            if(this.TotalRecords != null) responseMap.put('TotalRecords', this.TotalRecords);
            if(this.pageNumber != null) responseMap.put('pageNumber', this.pageNumber);
            if(this.limitToPage != null) responseMap.put('limitToPage', this.limitToPage);
            if(this.totalPages != null) responseMap.put('totalPages', this.totalPages);
            if(this.userDetails != null) responseMap.put('userDetails', this.userDetails);
            if(this.projectDetails != null) responseMap.put('projectDetails', this.projectDetails);
            if(this.projectDetails2 != null) responseMap.put('projectDetails2', this.projectDetails2);
            if(this.inventoryDetails != null) responseMap.put('inventoryDetails', this.inventoryDetails);
            if(this.buildingsDetails != null) responseMap.put('buildingsDetails', this.buildingsDetails);
            if(this.buildingsDetails2 != null) responseMap.put('buildingsDetails2', this.buildingsDetails2);
            if(this.salesBookingDetails != null) responseMap.put('salesBookingDetails', this.salesBookingDetails);
            if(this.paymentPlanDetails != null) responseMap.put('paymentPlanDetails', this.paymentPlanDetails);
            if(this.paymentSchedules != null) responseMap.put('paymentSchedules', this.paymentSchedules);
            if(this.customerUnitDetails != null) responseMap.put('customerUnitDetails', this.customerUnitDetails);
            return JSON.serialize(responseMap);
        }
    }

    public class projectInfoWrapper2{
        public String Project_Id;
        public String MarketingLongDescription;
        public String Project_Owner;
        public String Project_Name;
        public String Active_Property;
        public String Address;
        public String Address_Line;
        public String Expected_Completion_Date;
        public String Anticipated_Handover_Date;
        public String Project_Country;
        public String Description;
        public String Developer_Number;
        public String Operating_Unit;
        public String Project_City;
        public String Project_Code;
        public String Project_Currency;
        public String Property_Status;
        public String Seller_Name;
        public Decimal Starting_Area_Sqft;
        public Decimal Starting_Area_Sqmt;
        public Decimal Starting_Price;
        public Decimal Token_Max_Value;
        public String Start_Date;
        public String City;
        public String Master_Developer;
        public String Google_Location_Map;
        public String Registered_Name;
        public Decimal Token_Min_Value;
        public String Snagging_Appointment_Date;
        public Decimal Appointment_Days;
        public String End_Date;
        public String Project_Id_Foreign_Key;
        public Decimal Average_Cost_Per_Unit;
        public Decimal Discount_Price;
        public Decimal Unit_Type_wise_Token_Amount;
        public String Approved_Affection_Plan;
        public String RERA_Project_ID;
        public String Marketing_Status;
        public String Marketing_Typology;
        public String Marketing_View;
        public String Unit_View;
        public String Marketing_EOI_Flag;
        public String Similar_Projects;
        public String Near_by_15min;
        public String Near_by_30min;
        public String Near_by_60min;
        public Decimal Max_Price;
        public Decimal Max_Area_Sqft;
        public String Typology;
        public String Max_Bedrooms;
        public String Min_Bedrooms;
        public String Max_Bathrooms;
        public String Min_Bathrooms;
        public String Parking_Slots;
        public String Unit_Type;
        public String Unit_Defination;
        public List<MarketingDocuments> documentDetails;
        public List<AmenitiesWrapper> amenitiesDetails;
    }

    public class projectInfoWrapper{
        //With PrjectId
        public String Context_Value;
        public String MarketingLongDescription;
        public String Is_Villa;
        public String Portfolio;
        public String Swift_Code;
        public String Tenure;
        public Decimal Service_Charges;
        public String Civil_Defense_Available;
        public String Charges_Calculation_Type;
        public String Account_IBAN;
        public Decimal Assignment_Fee_Off_Plan;
        public Decimal Assignment_Fee_Ready;
        public String Bank_Account_Name;
        public String Bank_Account_Number;
        public String Bank_Name;
        public String Building_Completion_Certificate;
        public String Completion;
        public String Content_URL;
        public String District;
        public String Location;
        public String Master_Community_Arabic;
        public String Master_Community;
        public String Master_Developer_Address_Arabic;
        public String Master_Developer_Address;
        public String Master_Developer_Arabic;
        public Decimal Plot_Area_sqft;
        public String Plot_Number;
        public String Plot_Owner_Name;
        public String Project_Group;
        public String Project_Name_Arabic;
        public String RERA_Location_Area;
        public String RERA_Project_Name;
        public String Seller_Name_Arabic;
        public String TRN;
        public String Zone;
        public String Ownership_Type;
        public String Bank_Branch;
        public String KSA_Project;
        public String Penalty_Grace_Days;
        public String Sub_Community;
        public String Approved_by_Authority;
        public String Allow_SPA_Generation;
        public String Marketing_Name;
        public Decimal Rate;
        public String Charges_Name;
        public String Title_Deed;
        public String Flag_for_JV_Units;
        public String Bank_Account_Type;
        public String Bank_Remitter_ID;
        public String Business_Unit;
        public String Legal_Entity;
        public Decimal Price;
        public String Unit_Plan;
        public String Seller_Email;
        public String Description;
        public String Project_Name;
        public String Starting_Area_Sqft;
        public String Marketing_Status;
        public String Expected_Completion_Date;
        public String Start_Date;
        public String Marketing_Typology;
        public String Marketing_View;
        public String Marketing_EOI_Flag;
        public String Similar_Projects;
        public String Near_by_15min;
        public String Near_by_30min;
        public String Near_by_60min;
        public String Starting_Price;
        public Decimal Max_Price;
        public Decimal Max_Area_Sqft;
        public String Typology;
        public String Max_Bedrooms;
        public String Min_Bedrooms;
        public String Max_Bathrooms;
        public String Min_Bathrooms;
        public String Parking_Slots;
        public String Unit_Type;
        public String Unit_Defination;
        public String Project_Id;
        public String Active_Property;
        public String Address;
        public String Address_Line;
        public String Anticipated_Handover_Date;
        public Decimal Appointment_Days;
        public String Approved_Affection_Plan;
        public Decimal Average_Cost_Per_Unit;
        public String City;
        public String Developer_Number;
        public Decimal Discount_Price;
        public String End_Date;
        public String Google_Location_Map;
        public String Master_Developer;
        public String Operating_Unit;
        public String Project_City;
        public String Project_Code;
        public String Project_Country;
        public String Project_Id_Foreign_Key;
        public String Project_Owner;
        public String Property_Status;
        public String RERA_Project_ID;
        public String Registered_Name;
        public String Seller_Name;
        public String Snagging_Appointment_Date;
        public Decimal Starting_Area_Sqmt;
        public Decimal Token_Max_Value;
        public Decimal Token_Min_Value;
        public Decimal Unit_Type_wise_Token_Amount;
        public String Project_Currency;
        public Integer Available_Inventory_Count;
        public List<MarketingDocuments> documentDetails;
        public List<AmenitiesWrapper> amenitiesDetails;
    }

    public class inventoryInfoWrapper{
        public String Inventory_Id;
        public String Inventory_Name;
        public Double Area_sqft;
        public Double Area_sqmt1;
        public Double Available_Unit;
        public String Inventory_Status;
        public String No_of_Bedrooms;
        public Decimal No_of_Bathrooms;
        public String Unit_Type;
        public Decimal Unit_Selling_Price;
        public Decimal Token_Amount;
        //Marketing Fields
        public String Marketing_Description;
        public String Marketing_Status;
        public String Marketing_EOI_Date;
        public String Marketing_Typology;
        public String Typology;
        public Boolean Pool_Flag;
        public Boolean PublishBroker; //Added by Debayan 29/08/2025
        Public double Parking_Slot;
        public String Marketing_View;
        public String Marketing_EOI_Flag;
        public String Near_by_15min;
        public String Near_by_30min;
        public String Near_by_60min;
        public string Unit_Plan_URL;
        public String Google_Location_Map;
        public String Marketing_Min_Price;
        public String Marketing_Max_Price;
        public String Marketing_Max_Area;
        public String Marketing_Min_Area;
        public String projectId;
        public List<MarketingDocuments> documentDetails;
    }

    public class buildingsInfoWrapper{
        public String Building_Id;
        public String Name;
        public String Building_Name;
        public String Building_Owner;
        public String Account_IBAN;
        public String Address;
        public String Building_Code;
        public String Completion_Date;
        public Decimal Construction_Status;
        public String End_Date;
        public String Estimated_Completion_Date;
        public String Estimated_Handover_Date;
        public String Handover_Date;
        public String Start_Date;
        public Decimal Token_Deposit_Timeout_in_hours;
        public String Project;
        public String Rera_Inspection_Date;
        public String Property_Height;
        public Decimal Completion;
        public String Bank_Account_Name;
        public String Bank_Account_Number;
        public String Bank_Branch;
        public String Bank_Name;
        public String Building_Name_Arabic;
        public Decimal Down_Payment_Timeout_in_days;
        public String Swift_Code;
        public String Tenure;
        public String Ownership_Type;
        public String Permitted_Use;
        //Marketing Fields
        public String Marketing_Description;
        public String Marketing_Status;
        public String Marketing_EOI_Date;
        public String Marketing_Typology;
        public String Typology;
        public Boolean Pool_Flag;
        Public double Parking_Slot;
        public String Marketing_View;
        public String Marketing_EOI_Flag;
        public String Near_by_15min;
        public String Near_by_30min;
        public String Near_by_60min;
        public String Google_Location_Map;
        public String Marketing_Min_Price;
        public String Marketing_Max_Price;
        public String Marketing_Max_Area;
        public String Marketing_Min_Area;
        public List<MarketingDocuments> documentDetails;
    }

    public class buildingsInfoWrapper2{
        // with Id
        public String Building_Id;
        public String Name;
        public String Building_Name;
        public String Building_Owner;
        public String Account_IBAN;
        public String Address;
        public String Building_Code;
        public String Completion_Date;
        public Decimal Construction_Status;
        public String End_Date;
        public String Estimated_Completion_Date;
        public String Estimated_Handover_Date;
        public String Handover_Date;
        public String Start_Date;
        public Decimal Token_Deposit_Timeout_in_hours;
        public String Project;
        public String Rera_Inspection_Date;
        public String Property_Height;
        public Decimal Completion;
        //Marketing Fields
        public String Marketing_Description;
        public String Marketing_Status;
        public String Marketing_EOI_Date;
        public String Marketing_Typology;
        public String Marketing_View;
        public String Marketing_EOI_Flag;
        public String Near_by_15min;
        public String Near_by_30min;
        public String Near_by_60min;
        public String Google_Location_Map;
        public String Marketing_Min_Price;
        public String Marketing_Max_Price;
        public String Marketing_Max_Area;
        public String Marketing_Min_Area;
        public List<MarketingDocuments> documentDetails;
    }

    public class salesBookingInfoWrapper{
        public String Booking_Id;
        public String Sales_Id;
        //below fields added by Debayan 24 07
        public String Deal_Status;
        public boolean urrfSent;
        public boolean urrfSigned;
        public datetime urrfDueDate;
        public datetime tokenDueDate;
        public String kycApprovalStatus;
        public date dpDueDate;
        public boolean spaSigned;
        //above 5 fields added by Debayan 24 10 on request from Jad
        public boolean kycDone;
        public boolean tokenDone;

        public boolean spaSent;
        public date spaExecutionDate;
        public String oqoodStatus;
        public boolean oqoodPaid;
        public String SPA_Status;
        //above fields added by Debayan 24 07
        public String Unit_Name;
        public String Booking_Date;
        public String Project;
        public String Customer_Name;
        public Decimal Booking_Price;
        public String Status;
        public String Agency_Name;
        public String SPA_Generated;
        public String Doc_OK;
        public String SPA_Verified;
        public String Is_Downpayment_Extended_Already;
        public String Country;
        public String Email;
        public String Mobile_Number;
        public String Lead_Source;
        public String Campaign;
        public String Noted;
        public String EOI;
        public String Created_Date;
        public String Agent_FirstName;
        public String Agent_LastName;
        public String Sales_Exec1;
        public String Sales_Manager;
        public String Sales_Head;
        public String Sales_Manager2;
        public List<Id> unitIds;
        public List<String> unitNames;
        public Integer totalBuyersCount;
        public List<commissionWrapper> commissionDetails;
        public List<MarketingDocuments> DocumentDetails;
    }

    public class commissionWrapper{
        public List<DocumentDetailWrapper> DocumentDetails;
        public String CommissionId;
        public String Unit_Id;
        public String Unit_Name;
        public String Sale_Type;
        public Decimal Broker_Commission_Amount;
        public Decimal Broker_Commission_Percent;
        public Decimal VAT_Amount;
        public String VAT_Percentage;
        public Boolean Document_Available;
        public Boolean Doc_Reupload_Flag;
        public String commission_number;
        public Boolean Limit_Commission_Visibility_Individual; //Added by Debayan 14/08/2025
        Public String Doc_Reupload_Reason;
        Public String Commission_Category;//Added by Debayan 26/11/2025
        public String Broker_Commission;
        public String SD_Commission;
        public String SM_Commission;
        public String Commission_Amount;
        public String Approval_Status;
        public String Status;
        public String Payment_Status;
        public String Is_Broker_Sale;
        public String Sales_Booking_Id;
        public String Sales_Admin_Amount;
        public String VP_of_Sales_Amount;
        public String Agency_Commission;
        public String Agent_Name;
        public String Unregistered_Agency;
        public String Date_Of_Booking;
    }

    public class DocumentDetailWrapper {
        public Id Document_Id;
        public String Document_Name;
        public String Document_Type;
        public Integer Size_in_Bytes;
        public String Document_URL;
    }

    public class MarketingDocuments{
        public String Document_Id;
        public String Document_Name;
        public String Document_Type;
        public String Document_URL;
        public List<String> Document_URLs = new List<String>();
        public String Project_Name;
        public Integer Size_in_Bytes;
        public String SalesBooking_Id;
    }
    public class AmenitiesWrapper{
        public String Amenity_Id;
        public String Amenity_Name;
        public String isActive;
        public String Project_Id;
        public string Building_Id;
        public string Inventory_Id;
    }
    public class UserInfoWrapper{
        public String value;
        public String label;
    }
    public class CustomerUnitWrapper{
        public String Unit_Id;
        public String No_Bed_rooms;
        public String Unit_Price;
        public String Sellable_Area_Sqft;
        public string Status;
    }

    global class PaymentPlanWrapper{
        public String Payment_Plan_Id;
        public String Marketing_Name;//Added by Debayan 18/08/2025
        public String PlanName;
        public String CustomerUnitId;
        public String SalesBookingId;
        public String Project_Id;
        public String Status;
        public String Marketing_Description;
        public Decimal Total_Discount_Percent;
        public List<PaymentLineItemWrapper> PaymentTerms;
    }

    global class PaymentLineItemWrapper{
        public String LineItemId;
        public String LineItemName;
        public String PlanId;
        public String Total_Amount_Incl_VAT;
        public String Invoice_Generated;
        public String Installment;
        public String Percentage;
        public String Due_Type;
        public String Collected_Percentage;
        public String Invoice_Status;
        public String VAT_Amount;
        public String Forecast_Payment_Date;
        public String Final_Amount;
        public String Payment_Date;
        public String Balance_to_Pay;
        public String Due_Amount_Number;

    }
    public class PaymentScheduleWrapper{
        public String PaymentSchedule_Id;
        public String PaymentScheduleName;
        public String PaymentPlan_Id;
        public String Percent;
        public String Installment;
        public String Discount;
        public String Due_Type;
    }
    public class DocumentWrapper {
        public String fileName;
        public String fileType;
        public Id contentVersionId;
        public String documentBlobBase64;
    }

}