@RestResource(urlMapping='/api/EoiAPI/*')
global without sharing class EoiAPI{

    @HttpGet
    global static ResponseWrapper handleGetRequests(){
        ResponseWrapper returnResponse = new ResponseWrapper();
        RestRequest req = RestContext.request;
        String path = req.requestURI;
        String pageNumStr  = req.params.get('page');
        String limitStr = req.params.get('limit');

        Integer pageNum = String.isNotBlank(pageNumStr) ? Integer.valueOf(pageNumStr) : null;
        Integer limitToPage = String.isNotBlank(limitStr) ? Integer.valueOf(limitStr) : null;

        try {
            String requestBody = req.requestBody.toString();

            if(path.endsWith('/EOIDetails')){
                return getEOIRecords(pageNum,limitToPage);
            }else if(path.endsWith('/EOIPaymentReceipt')){
                return getEOIPaymentDetails();
            }else{
                returnResponse.isSuccess = false;
                returnResponse.statusCode = 400;
                returnResponse.message = 'Invalid endpoint.';
            }
        }catch(Exception e){
            returnResponse.isSuccess = false;
            returnResponse.statusCode = 400;
            returnResponse.message = 'Failure: ' + e.getMessage();
            Logger.createLog('EXCEPTION', null, e, null,null, 'Failure',null);
        }
        return returnResponse;
    }

    @HttpPost
    global static ResponseResults handlePostRequests(){
        ResponseResults returnResponse = new ResponseResults();
        RestRequest req = RestContext.request;
        String path = req.requestURI;

        try {
            String requestBody = req.requestBody.toString();

            if(path.endsWith('/GenerateEOI')){
                returnResponse = createEOI();
            }else if(path.endsWith('/CreatePaymentReceipt')){
                returnResponse = createPaymentReceiptForEOI();
            }else if(path.endsWith('/createEOIWithPaymentReceipt')){
                returnResponse = createEOIWithPaymentReceipt();
            }
            else{
                returnResponse.isSuccess = false;
                returnResponse.statusCode = 400;
                returnResponse.message = 'Invalid endpoint.';
            }
        } catch (Exception e) {
            returnResponse.isSuccess = false;
            returnResponse.statusCode = 400;
            returnResponse.message = 'Failure: ' + e.getMessage();
            Logger.createLog('EXCEPTION', null, e, null,null, 'Failure',null);
        }
        RestResponse res = RestContext.response;
        res.statusCode = returnResponse.statusCode;
        return returnResponse;
    }


    public static ResponseWrapper getEOIRecords(Integer pageNum, Integer limitToPage){
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<eoiInfoWrapper> listData= new List<eoiInfoWrapper>();
        RestRequest req = RestContext.request;
        String role = req.params.get('role');
        String email = req.params.get('email');
        String query;
        integer totalPages;
        try{
            List<String> whereConditions = new List<String>();
            if (String.isNotBlank(email)) {
                String escapedEmail = String.escapeSingleQuotes(email);
                if(role?.toLowerCase() == 'owner') {
                    whereConditions.add('Agency_Name__r.Company_Email__c = \'' + escapedEmail + '\'');
                }else {
                    whereConditions.add('Created_By_App_Email__c = \'' + escapedEmail + '\'');
                }
            }
            String whereClause = '';
            if (!whereConditions.isEmpty()) {
                whereClause = ' WHERE ' + String.join(whereConditions, ' AND ');
            }
            Integer totalRecords = Database.countQuery('SELECT COUNT() FROM EOI__c' + whereClause);
            query = 'SELECT Id,Address__c,Address_Line__c,Agency_Employee__c,Agency_Name__c,Created_By_App_Email__c,Representative_First_Name__c,Autorization_Code__c,EOI_Payment_Status__c,CreatedDate, '
                +' Bank_Name__c,Booking_Type__c,Buyer_Name__c,Buyer_Type__c,Campaign__c,Cheque__c,Cheque_Date__c,Cities__c,Company_Address__c, '
                +' Company_Email__c,Company_Name__c,Company_Registration_Date__c,Company_Registration_No__c,Company_Registration_Place__c,Country__c,Country_of_Residence__c, '  //K1
                +' Country_Code__c,Account__r.Name,Account__c,Lead__c,Deposit_Amount__c,Deposit_Amount_In_Words__c,EID_Expiry_Date__c,EID_No__c,EID_Number__c,'
                +' Email_Address__c,Name,First_Applicant_Address__c,First_Name__c,Last_Name__c,Representative_Last_Name__c, Lead__r.Name,Mobile__c,Mobile_Country_Code__c,Mobile_Phone__c, '
                +' Mode_of_Payment__c,National_ID_Expiry_Date__c,National_ID_Number__c,Nationality__c,Passport__c,Passport_Expiry_Date__c, '
                +' Passport_No__c,Payment_Status__c,Postal_Code__c,Project_Name__c,Project__c,Project__r.Name,Resident_Type__c,Risk_Category__c,Sales_Manager__c,Sales_Manager__r.Name, '
                +' Status__c,Title__c,Trade_License_Expiry_Date__c,Trade_License_Number__c,Unit_Preferences__c,Agent__c, Middle_Name__c,(select id,Payment_Mode__c,Sales_Claimed_Amount__c,Cheque_Issued_By__c,Proof_of_Payment_Reference__c,Payment_Date__c,ID_of_issuer_PP_EID__c from Mode_Of_Payments__r) FROM EOI__c' +whereClause;

            // Added Pagination Only If limitToPage is Provided
            if(limitToPage != null){
                Integer offsetValue = (pageNum - 1) * limitToPage;
                query += ' ORDER BY CreatedDate DESC LIMIT ' + String.valueOf(limitToPage) + ' OFFSET ' + String.valueOf(offsetValue);
            }else{
                query += ' ORDER BY CreatedDate DESC';
            }
            List<EOI__c> eoiList = Database.query(query);
            returnResponse.TotalRecords = totalRecords;
            if(!eoiList.isEmpty()){
                Map<Id, List<EoiAPI.UnitPreferencesWrapper>> unitPreferenceMap = getUnitPreferences(new Map<Id, EOI__c>(eoiList).keySet());
                Map<String, Agency_Employee__c> getRepresentativeMap = getRepresentativeMap(eoiList);// added by Manju
                for(EOI__c eoi: eoiList){
                    eoiInfoWrapper wrapper =new eoiInfoWrapper();
                    wrapper.EOI_Id = eoi.Id;
                    wrapper.EOI_Name = eoi.Name;
                    wrapper.Created_Date = eoi.CreatedDate.format('yyyy-MM-dd');
                    wrapper.Address = eoi.Address__c;
                    wrapper.Address_Line = eoi.Address_Line__c;
                    wrapper.Agency_Employee = eoi.Agency_Employee__c;
                    wrapper.Agency_Name = eoi.Agency_Name__c;
                    wrapper.Autorization_Code = eoi.Autorization_Code__c;
                    wrapper.Bank_Name = eoi.Bank_Name__c;
                    wrapper.Booking_Type = eoi.Booking_Type__c;
                    wrapper.Buyer_Name = eoi.Buyer_Name__c;
                    wrapper.Buyer_Type = eoi.Buyer_Type__c;
                    wrapper.Campaign = eoi.Campaign__c;
                    wrapper.Cheque_No = eoi.Cheque__c;
                    wrapper.Cheque_Date = eoi.Cheque_Date__c != null ? String.valueof(eoi.Cheque_Date__c) : '';
                    wrapper.City = eoi.Cities__c;
                    wrapper.Company_Address = eoi.Company_Address__c;
                    wrapper.Company_Email = eoi.Company_Email__c;
                    wrapper.Company_Name = eoi.Company_Name__c;
                    wrapper.Company_Registration_Date = eoi.Company_Registration_Date__c != null ? String.valueOf(eoi.Company_Registration_Date__c) : '';
                    wrapper.Company_Registration_No = eoi.Company_Registration_No__c;
                    wrapper.Company_Registration_Place = eoi.Company_Registration_Place__c;
                    wrapper.Nationality = eoi.Country__c; //K1
                    wrapper.Country = eoi.Country_of_Residence__c; //K1
                    wrapper.Country_Code = eoi.Country_Code__c;
                    wrapper.Account = eoi.Account__c != null ? eoi.Account__r.Name : '';
                    wrapper.Deposit_Amount = eoi.Deposit_Amount__c;
                    wrapper.Deposit_Amount_In_Words = eoi.Deposit_Amount_In_Words__c;
                    wrapper.EID_Expiry_Date = eoi.EID_Expiry_Date__c != null ? String.valueOF(eoi.EID_Expiry_Date__c) : '';
                    wrapper.EID_No = eoi.EID_No__c;
                    wrapper.EID_Number = eoi.EID_Number__c;
                    wrapper.Email_Address = eoi.Email_Address__c;
                    wrapper.First_Applicant_Address = eoi.First_Applicant_Address__c;
                    if (eoi.Buyer_Type__c == 'Company') {
                        wrapper.Representative_First_Name = eoi.Representative_First_Name__c;
                        wrapper.Representative_Last_Name = eoi.Representative_Last_Name__c;
                    } else {
                        wrapper.First_Name = eoi.First_Name__c;
                        wrapper.Last_Name = eoi.Last_Name__c;
                        wrapper.Middle_Name = eoi.Middle_Name__c;
                    }
                    wrapper.Middle_Name = eoi.Middle_Name__c;
                    wrapper.Lead = eoi.Lead__c != null ? eoi.Lead__r.Name : '';
                    wrapper.Mobile = eoi.Mobile__c;
                    wrapper.Mobile_Country_Code = eoi.Mobile_Country_Code__c;
                    wrapper.Mobile_Phone = eoi.Mobile_Phone__c;
                    wrapper.Mode_of_Payment = eoi.Mode_of_Payment__c;
                    wrapper.National_ID_Expiry_Date = eoi.National_ID_Expiry_Date__c != null ? String.valueof(eoi.National_ID_Expiry_Date__c) : '';
                    wrapper.National_ID_Number = eoi.National_ID_Number__c;
                    wrapper.Nationality = eoi.Nationality__c;
                    wrapper.Passport_Expiry_Date = eoi.Passport_Expiry_Date__c != null ? String.valueof(eoi.Passport_Expiry_Date__c) : '';
                    wrapper.Passport_No = eoi.Passport_No__c;
                    wrapper.Payment_Status = eoi.Payment_Status__c;
                    wrapper.Postal_Code = eoi.Postal_Code__c;
                    wrapper.Project_Name = eoi.Project_Name__c;
                    wrapper.ProjectId = eoi.Project__c;
                    wrapper.Project_Name = eoi.Project__r.Name;
                    wrapper.Resident_Type = eoi.Resident_Type__c;
                    wrapper.Risk_Category = eoi.Risk_Category__c;
                    wrapper.Sales_Manager = eoi.Sales_Manager__c != null ? eoi.Sales_Manager__r.name : '';
                    wrapper.Status = eoi.Status__c;
                    wrapper.Title = eoi.Title__c;
                    wrapper.Trade_License_Expiry_Date = eoi.Trade_License_Expiry_Date__c != null ? String.valueOf(eoi.Trade_License_Expiry_Date__c) : '';
                    wrapper.Trade_License_Number = eoi.Trade_License_Number__c;
                    wrapper.Unit_Preferences = eoi.Unit_Preferences__c;
                    wrapper.Agent = eoi.Agency_Name__c;
                    wrapper.Payment_Status = eoi.EOI_Payment_Status__c;
                    wrapper.unitPreferenceDetails = unitPreferenceMap.get(eoi.Id);
                    if(!String.isEmpty(eoi.Created_By_App_Email__c) && getRepresentativeMap.containsKey(eoi.Created_By_App_Email__c)) {// Added by Manju
                        wrapper.Agent_FirstName = getRepresentativeMap.get(eoi.Created_By_App_Email__c)?.First_Name__c;
                        wrapper.Agent_LastName = getRepresentativeMap.get(eoi.Created_By_App_Email__c)?.Last_Name__c;
                    }
                    if(eoi.Mode_of_Payments__r.size() > 0){
                        list<EOIPaymentMiniWrapper> mpList = new list<EOIPaymentMiniWrapper>();
                        for(Mode_of_Payment__c mp :  eoi.Mode_of_Payments__r){
                            EOIPaymentMiniWrapper mpWrapper = new EOIPaymentMiniWrapper();
                            mpWrapper.Mode_of_Payment = mp.Id;
                            mpWrapper.Sales_Claimed_Amount = mp.Sales_Claimed_Amount__c;
                            mpWrapper.Payment_Mode = mp.Payment_Mode__c;
							mpWrapper.Cheque_Issued_By  = mp.Cheque_Issued_By__c;
							mpWrapper.Transaction_Reference = mp.Proof_of_Payment_Reference__c;
							mpWrapper.Transaction_Date = mp.Payment_Date__c;
							mpWrapper.ID_of_issuer_PP_EID = mp.ID_of_issuer_PP_EID__c;
                            mpList.add(mpWrapper);
                        }
                       Wrapper.Payment_Receipts = mpList;
                    }

                    listData.add(wrapper);
                }
            }
            if(totalRecords != null && limitToPage != null){
                totalPages = (Integer)Math.ceil((Decimal)totalRecords / limitToPage);
            }
            if(!listData.isEmpty() && totalPages != null){
                returnResponse.setSuccessResponse(listData, 'Success', pageNum, limitToPage, totalPages, totalRecords);
            }else{
                returnResponse.setSuccessResponse(listData, 'Success');
            }
        }
        catch(exception e){
            returnResponse.isSuccess = false;
            returnResponse.message ='Failure';
            returnResponse.statusCode = 400;
            returnResponse.eoiDetails = listData;

        }
        return returnResponse;
    }

    public static ResponseWrapper getEOIPaymentDetails(){

        ResponseWrapper returnResponse = new ResponseWrapper();
        List<EOIReceiptWrapper> listData = new List<EOIReceiptWrapper>();
        RestRequest req = RestContext.request;
        String recordId = req.params.get('id');
        String email = req.params.get('email');
        String role = req.params.get('role');
        List<String> agencyFilters = new List<String>();
        if (!String.isBlank(email)) {
            agencyFilters.add('Agency_Name__r.Email__c = :email');
        }
        if (!String.isBlank(role)) {
            agencyFilters.add('Agency_Name__r.Role__c = :role');
        }
        //composing soql for EOI with agency filters
        String eoiQuery = 'SELECT Id FROM EOI__c WHERE Id = :recordId';
        if (!agencyFilters.isEmpty()) {
            String agencyFilterString = String.join(agencyFilters, ' OR ');
            eoiQuery += ' AND (' + agencyFilterString + ')';
        }
        List<EOI__c> filteredEOIs = Database.query(eoiQuery);

        try {
            if (filteredEOIs.isEmpty()) {
                returnResponse.isSuccess = false;
                returnResponse.statusCode = 404;
                returnResponse.message = 'No EOI found matching the given criteria.';
                return returnResponse;
            }
        } catch (Exception e) {
            returnResponse.setErrorResponse(e);
            return returnResponse;
        }

        List<Id> eoiIds = new List<Id>();
        for (EOI__c e : filteredEOIs) {
            eoiIds.add(e.Id);
        }
        String receiptQuery = 'SELECT Id, Name, EOI__c, EOI__r.Name, EOI__r.Payment_Date__c,EOI__r.Payment_Done__c, ' +
            'Receipt_Amount_Number__c, Mode_of_Payment__c, Receipt_Method_Name__c ' +
            'FROM Receipt__c WHERE EOI__c IN :eoiIds';
        List<Receipt__c> receiptList = Database.query(receiptQuery);

        returnResponse.TotalRecords = receiptList.size();

        if(!receiptList.isEmpty()){
            for(Receipt__c re: receiptList){

                EOIReceiptWrapper wrapper = new EOIReceiptWrapper();
                wrapper.EOI_Id = re.EOI__c;
                wrapper.Mode_of_Payment = re.Mode_of_Payment__c;
                wrapper.Receipt_Amount = re.Receipt_Amount_Number__c;
                wrapper.Receipt_Method = re.Receipt_Method_Name__c;
                wrapper.Payment_Date = re.EOI__r.Payment_Date__c;
                wrapper.Payment_Done = re.EOI__r.Payment_Done__c;
                listData.add(wrapper);
            }
            returnResponse.setSuccessResponse(listData, 'Success');
        }
        return returnResponse;
    }
    //method for EOI creation
    public static ResponseResults createEOI() {
        ResponseResults result = new ResponseResults();

        try {
            RestRequest request = RestContext.request;
            eoiInfoWrapper wrapperEOI = (eoiInfoWrapper)System.JSON.deserialize(request.requestBody.toString(), eoiInfoWrapper.class);


            if (wrapperEOI != null) {
                EOI__c eoiObj = new EOI__c();
                eoiObj.Booking_Type__c = wrapperEOI.Booking_Type;
                eoiObj.FlyIn__c = wrapperEOI.flyin_required; //Added by Manju
                eoiObj.Middle_Name__c = wrapperEOI.MiddleName;
                eoiObj.Project__c = wrapperEOI.ProjectId;
                eoiObj.Buyer_Type__c = wrapperEOI.Buyer_Type;
                eoiObj.Agency_Name__c = wrapperEOI.Agency_Id;
                eoiObj.Mobile__c = wrapperEOI.Mobile;
                eoiObj.Country_Code__c = wrapperEOI.Mobile_Country_Code;
                if (wrapperEOI.Mode_of_Payment == 'Cheque' && wrapperEOI.EOIAttachments != null) {
                    for(AttachmentWrapper att : wrapperEOI.EOIAttachments){
                        if (att.Mode_of_Payment == 'Cheque') {
                            eoiObj.Cheque__c = att.Transaction_Reference;
                            if(att.Transaction_Date != null){
                                eoiObj.Cheque_Date__c = Date.valueOf(att.Transaction_Date);
                            }
                            eoiObj.Bank_Name__c = att.Cheque_Issued_By;
                            break;
                        }
                    }
                }
                if (!String.isEmpty(wrapperEOI.leadID)) {
                    eoiObj.Lead__c = wrapperEOI.leadID;
                }
                if (wrapperEOI.unitPreferenceDetails != null && !wrapperEOI.unitPreferenceDetails.isEmpty()) {
                    eoiObj.UnitPrefernces_App__c = wrapperEOI.unitPreferenceDetails[0].UnitPrefernces_App;
                }
                if (!String.isEmpty(wrapperEOI.Comment)) {
                    eoiObj.Additional_Comments__c = wrapperEOI.Comment;
                }
                if (wrapperEOI.Buyer_Type == 'Individual') {
                    List<Account> existingCustomers = [SELECT Id FROM Account WHERE PersonEmail = :wrapperEOI.Email_Address ORDER BY Createddate DESC];
                    if (!existingCustomers.isEmpty()) {
                        eoiObj.Account__c = existingCustomers[0].Id;
                    } else {
                        Id recordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId();
                        Account acc = new Account();
                        acc.RecordTypeId = recordTypeId;
                        acc.FirstName = wrapperEOI.First_Name;
                        acc.LastName = wrapperEOI.Last_Name;
                        acc.PersonEmail = wrapperEOI.Email_Address;
                        acc.MiddleName = wrapperEOI.Middle_Name;
                        acc.First_Name__c = wrapperEOI.First_Name;
                        acc.Last_Name__c = wrapperEOI.Last_Name;
                        acc.Email_Address__c = wrapperEOI.Email_Address;
                        acc.Middle_Name__c = wrapperEOI.Middle_Name;
                        acc.National_ID__c = !String.isEmpty(wrapperEOI.National_ID_Number) ? wrapperEOI.National_ID_Number : null;
                        acc.National_ID_Expiry_Date__c = !String.isEmpty(wrapperEOI.National_ID_Expiry_Date) ? Date.valueOf(wrapperEOI.National_ID_Expiry_Date) : null;
                        if (!String.isEmpty(wrapperEOI.Passport_No)) {
                            acc.Passport_Number__c = wrapperEOI.Passport_No;
                        }
                        if (!String.isEmpty(wrapperEOI.Passport_Expiry_Date)) {
                            acc.Passport_Expiry_Date__c = Date.valueOf(wrapperEOI.Passport_Expiry_Date);
                        }
                        insert acc;
                        eoiObj.Account__c = acc.Id;
                    }
                    eoiObj.First_Name__c = wrapperEOI.First_Name;
                    eoiObj.Last_Name__c = wrapperEOI.Last_Name;
                    eoiObj.Middle_Name__c = wrapperEOI.Middle_Name;
                    eoiObj.Email_Address__c = wrapperEOI.Email_Address;
                    eoiObj.Resident_Type__c = wrapperEOI.Resident_Type;
                    eoiObj.First_Applicant_Address__c = wrapperEOI.Address;
                    eoiObj.Country__c =wrapperEOI.Nationality;//K1
                    eoiObj.Country_of_Residence__c =wrapperEOI.Country;//K1
                    eoiObj.Cities__c = wrapperEOI.City;
                    eoiObj.Postal_Code__c = wrapperEOI.Postal_Code;
                    eoiObj.From_App__c = true;
                    if (!String.isEmpty(wrapperEOI.createdByEmailBA)) {
                        eoiObj.Created_By_App_Email__c = wrapperEOI.createdByEmailBA;
                        List<Agency_Employee__c> agencyEmps = [SELECT Id, First_Name__c, Last_Name__c FROM Agency_Employee__c WHERE Signatory_Email__c = :wrapperEOI.createdByEmailBA];
                        if (!agencyEmps.isEmpty()) {
                            eoiObj.Representative_First_Name__c = agencyEmps[0].First_Name__c;
                            eoiObj.Representative_Last_Name__c = agencyEmps[0].Last_Name__c;
                        }
                    }
                    if (!String.isEmpty(wrapperEOI.National_ID_Number)) {
                        eoiObj.National_ID_Number__c = wrapperEOI.National_ID_Number;
                    }
                    if (!String.isEmpty(wrapperEOI.National_ID_Expiry_Date)) {
                        eoiObj.National_ID_Expiry_Date__c = Date.valueOf(wrapperEOI.National_ID_Expiry_Date);
                    }
                    if (!String.isEmpty(wrapperEOI.Passport_No)) {
                        eoiObj.Passport_No__c = wrapperEOI.Passport_No;
                    }
                    if (!String.isEmpty(wrapperEOI.Passport_Expiry_Date)) {
                        eoiObj.Passport_Expiry_Date__c = Date.valueOf(wrapperEOI.Passport_Expiry_Date);
                    }
                } else if (wrapperEOI.Buyer_Type == 'Company') {
                    List<Account> existingCustomers = [SELECT Id FROM Account WHERE PersonEmail = :wrapperEOI.Company_Email ORDER BY Createddate DESC];
                    if (!existingCustomers.isEmpty()) {
                        eoiObj.Account__c = existingCustomers[0].Id;
                    } else {
                        Id recordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Business_Account').getRecordTypeId();
                        Account acc = new Account();
                        acc.RecordTypeId = recordTypeId;
                        acc.Name = String.isBlank(wrapperEOI.Company_Name)
                            ? (String.isBlank(wrapperEOI.Representative_First_Name) && String.isBlank(wrapperEOI.Representative_Last_Name)
                                ? 'Company'
                                : (wrapperEOI.Representative_First_Name + ' ' + wrapperEOI.Representative_Last_Name).trim())
                            : wrapperEOI.Company_Name;
                        acc.First_Name__c = wrapperEOI.Representative_First_Name;
                        acc.Last_Name__c = wrapperEOI.Representative_Last_Name;
                        acc.Middle_Name__c = wrapperEOI.Representative_Middle_Name;
                        acc.Email_Address__c = wrapperEOI.Company_Email;
                        insert acc;
                        eoiObj.Account__c = acc.Id;
                    }
                    eoiObj.Representative_First_Name__c = wrapperEOI.Representative_First_Name;
                    eoiObj.Representative_Middle_Name__c = wrapperEOI.Representative_Middle_Name;
                    eoiObj.Representative_Last_Name__c = wrapperEOI.Representative_Last_Name;
                    eoiObj.Company_Name__c = wrapperEOI.Company_Name;
                    eoiObj.Company_Email__c = wrapperEOI.Company_Email;
                    if (!String.isEmpty(wrapperEOI.Trade_License_Expiry_Date)) {
                        eoiObj.Trade_License_Expiry_Date__c = Date.valueOf(wrapperEOI.Trade_License_Expiry_Date);
                    }
                    eoiObj.Trade_License_Number__c = wrapperEOI.Trade_License_Number;
                    eoiObj.From_App__c = true;
                    if (!String.isEmpty(wrapperEOI.createdByEmailBA)) {
                        eoiObj.Created_By_App_Email__c = wrapperEOI.createdByEmailBA;
                    }
                }

                // Payment Details
                eoiObj.Deposit_Amount__c = wrapperEOI.Deposit_Amount;
                eoiObj.Currency__c = wrapperEOI.Currency_Code;
                eoiObj.Exchange_Rate__c = wrapperEOI.Exchange_Rate;
                eoiObj.Mode_of_Payment__c = wrapperEOI.Mode_of_Payment;
                eoiObj.Status__c = 'EOI Received';

                // Deposit amount negative validation - added by Akshay
                if(wrapperEOI.Deposit_Amount <= 0){
                    result.statusCode = 400;
                    result.isSuccess = false;
                    result.message = 'Deposit Amount must be greater than 0';
                    return result;
                }
                // EOI creation
                insert eoiObj;

                // Inserting unit preferences
                if (wrapperEOI.unitPreferenceDetails != null && !wrapperEOI.unitPreferenceDetails.isEmpty()) {
                    insertUnitPreferences(wrapperEOI.unitPreferenceDetails, eoiObj.Id);
                }

                // Attachments creation
                if (wrapperEOI.EOIAttachments != null) {
                    for (AttachmentWrapper attachment : wrapperEOI.EOIAttachments) {
                        AgencyDetailsUpdateHelper.handleAttachments(attachment.base64, attachment.fileName, attachment.documentType, eoiObj.Id);
                    }
                }

                if (wrapperEOI.EOIAttachments != null && !wrapperEOI.EOIAttachments.isEmpty()) {
                    List<Mode_Of_Payment__c> mopList = new List<Mode_Of_Payment__c>();
                    for (AttachmentWrapper att : wrapperEOI.EOIAttachments) {
                        if (String.isNotBlank(att.Mode_of_Payment)){
                            Mode_Of_Payment__c mop = new Mode_Of_Payment__c();
                            mop.EOI__c = eoiObj.Id;
                            mop.Payment_Mode__c = att.Mode_of_Payment;
                            mop.Sales_Claimed_Amount__c = att.Sales_Claimed_Amount;
                            mop.Cheque_Issued_By__c = att.Cheque_Issued_By;
                            mop.Proof_of_Payment_Reference__c = att.Transaction_Reference;
                            mop.Payment_Date__c = att.Transaction_Date != null ? Date.valueOf(att.Transaction_Date) : null;
                            mop.ID_of_issuer_PP_EID__c = att.ID_of_issuer_PP_EID;
                            mop.Bank_Name__c = att.Bank_Name;
                            mopList.add(mop);
                        }
                    }
                    if (!mopList.isEmpty()) {
                        insert mopList;
                    }
                }else if (!String.isEmpty(eoiObj.Mode_of_Payment__c)) {
                    Mode_Of_Payment__c mop = new Mode_Of_Payment__c();
                    mop.EOI__c = eoiObj.Id;
                    mop.Payment_Mode__c = eoiObj.Mode_of_Payment__c;
                    insert mop;
                }else if(eoiObj.Mode_of_Payment__c == 'Online Payment'){  //Added this logic for online payment mode of payment, so that without EOI attachment being sent in the request body, we should be able to create mode of payment records - Amar Mishra
                    Mode_Of_Payment__c mop = new Mode_Of_Payment__c();
                    mop.EOI__c = eoiObj.Id;
                    mop.Payment_Mode__c = eoiObj.Mode_of_Payment__c;
                    mop.Payment_Date__c = Date.today();
                    insert mop;
                }

                // Receipt creation only when Mode_of_Payment__c is online Payment
                if (eoiObj.Mode_of_Payment__c == 'Online Payment') {
                    Receipt__c newReceipt = new Receipt__c();
                    newReceipt.EOI__c = eoiObj.Id;
                    newReceipt.Receipt_Amount_Number__c = eoiObj.Deposit_Amount__c;
                    newReceipt.Mode_of_Payment__c = 'E-Portal';
                    newReceipt.Currency__c = eoiObj.Currency__c;
                    newReceipt.Receipt_Date__c = System.today();
                    newReceipt.Unidentified__c = true;
                    newReceipt.Project__c = eoiObj.Project__c;
                    newReceipt.Authorization_Code__c = eoiObj.Autorization_Code__c;
                    newReceipt.Lead__c = eoiObj.Lead__c;
                    newReceipt.Payment_ReferenceId__c = wrapperEOI.Transaction_Id;
                    try {
                        insert newReceipt;
                    } catch (Exception e) {
                        result.EOI_Id = eoiObj.Id;
                        result.message = 'EOI created, but receipt creation failed: ' + e.getMessage();
                        result.statusCode = 201;
                        result.isSuccess = true;
                        return result;
                    }
                }
                result.EOI_Id = eoiObj.Id;
                result.message = 'EOI record created successfully';
                result.isSuccess = true;
                result.statusCode = 200;
            }
        } catch (Exception e) {
            result.message = 'Exception: ' + e.getMessage();
            result.statusCode = 400;
            result.isSuccess = false;
        }

        return result;
    }
    // Create Receipt on EOI when Broker portal send data.
    public static ResponseResults createPaymentReceiptForEOI(){
        ResponseResults returnResponse = new ResponseResults();
        List<Receipt__c> listToInsert = new List<Receipt__c>();

        try {
            RestRequest req = RestContext.request;
            String requestBodyStr = req.requestBody.toString();
            EOIPaymentReceiptWrapper receiptWrapper = (EOIPaymentReceiptWrapper) System.JSON.deserialize(requestBodyStr, EOIPaymentReceiptWrapper.class);

            if (receiptWrapper == null) {
                returnResponse.message = 'Invalid request: Deserialized object is null';
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                return returnResponse;
            }

            List<EOI__c> eoiList = [SELECT Id, Project__c FROM EOI__c WHERE Id = :receiptWrapper.Eoi_Id LIMIT 1];
            if (eoiList.isEmpty()){
                returnResponse.message = 'EOI record not found for Provided EOI Id';
                returnResponse.statusCode = 404;
                returnResponse.isSuccess = false;
                return returnResponse;
            }

            EOI__c eoi = eoiList[0];
            eoi.Payment_Date__c = System.today();
            eoi.Payment_Done__c = true;
            eoi.Autorization_Code__c = receiptWrapper.authorization_code;
            eoi.EOI_Payment_Status__c = 'Paid';
            if(receiptWrapper.ProjectId != null && receiptWrapper.ProjectId != eoi.Project__c) eoi.Project__c = receiptWrapper.ProjectId;

            Receipt__c newReceipt = new Receipt__c();
            newReceipt.EOI__c = eoi.Id;
            newReceipt.Receipt_Amount_Number__c = Decimal.valueOf(receiptWrapper.amount);
            newReceipt.Mode_of_Payment__c = receiptWrapper.payment_option;
            newReceipt.Mode_of_Payment__c = 'Credit Card';
            newReceipt.Unidentified__c = false;
            newReceipt.Currency__c = receiptWrapper.Currency_Code;
            newReceipt.Receipt_Date__c = system.today();
            newReceipt.Receipt_Category__c = 'Token Amount';
            newReceipt.Project__c = eoi.Project__c;
            newReceipt.Authorization_Code__c = receiptWrapper.authorization_code;
            listToInsert.add(newReceipt);


            //Receipt amount negative validation - added by Akshay
            if(newReceipt.Receipt_Amount_Number__c <= 0){
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                returnResponse.message = 'Receipt Amount must be greater than 0';
                return returnResponse;
            }

            try {
                insert newReceipt;
                update eoi;
                if(listToInsert != null && receiptWrapper.EOIPaymentAttachments != null){
                    for(AttachmentWrapper attachment : receiptWrapper.EOIPaymentAttachments){
                        AgencyDetailsUpdateHelper.handleAttachments(attachment.base64, attachment.fileName, attachment.documentType, newReceipt.Id);
                    }
                }
            } catch (Exception dmlEx) {
                returnResponse.message = 'DML Error: ' + dmlEx.getMessage();
                returnResponse.statusCode = 500;
                returnResponse.isSuccess = false;
                return returnResponse;
            }

            returnResponse.message = 'Receipt created successfully';
            returnResponse.statusCode = 200;
            returnResponse.isSuccess = true;

        }catch(Exception e){
            returnResponse.message = 'Error: ' + e.getMessage();
            returnResponse.statusCode = 500;
            returnResponse.isSuccess = false;
        }

        return returnResponse;
    }
    //New Method to create EOI and Payment receiept together
    public static ResponseResults createEOIWithPaymentReceipt(){
        ResponseResults result = new ResponseResults();

        try{
            RestRequest request = RestContext.request;
            String requestBodyStr = request.requestBody.toString();
            CombinedEOIPaymentWrapper combinedWrapper = (CombinedEOIPaymentWrapper) System.JSON.deserialize(requestBodyStr, CombinedEOIPaymentWrapper.class);
            if(combinedWrapper == null || combinedWrapper.eoiDetails == null){
                result.message = 'Invalid request: Missing EOI details';
                result.statusCode = 400;
                result.isSuccess = false;
                return result;
            }
            EOI__c eoiObj = new EOI__c();
            //mapping fields from the request
            eoiObj.Booking_Type__c = combinedWrapper.eoiDetails.Booking_Type;
            eoiObj.Project__c = combinedWrapper.eoiDetails.ProjectId;
            eoiObj.Buyer_Type__c = combinedWrapper.eoiDetails.Buyer_Type;
            eoiObj.Agency_Name__c = combinedWrapper.eoiDetails.Agency_Id;
            eoiObj.Mobile__c = combinedWrapper.eoiDetails.Mobile;
            eoiObj.Country_Code__c = combinedWrapper.eoiDetails.Mobile_Country_Code;

            if(combinedWrapper.eoiDetails.Buyer_Type == 'Individual'){
                eoiObj.First_Name__c = combinedWrapper.eoiDetails.First_Name;
                eoiObj.Last_Name__c = combinedWrapper.eoiDetails.Last_Name;
                eoiObj.Middle_Name__c = combinedWrapper.eoiDetails.Middle_Name;
                eoiObj.Email_Address__c = combinedWrapper.eoiDetails.Email_Address;
                eoiObj.Resident_Type__c = combinedWrapper.eoiDetails.Resident_Type;
                eoiObj.First_Applicant_Address__c = combinedWrapper.eoiDetails.Address;
                eoiObj.Country__c = combinedWrapper.eoiDetails.Nationality; //K1
                eoiObj.Country_of_Residence__c =combinedWrapper.eoiDetails.Country; //K1
                eoiObj.Cities__c = combinedWrapper.eoiDetails.City; //K1
                eoiObj.Postal_Code__c = combinedWrapper.eoiDetails.Postal_Code;
                if(combinedWrapper.eoiDetails.Resident_Type == 'UAE'){
                    eoiObj.National_ID_Number__c = combinedWrapper.eoiDetails.National_ID_Number;
                    if (String.isNotBlank(combinedWrapper.eoiDetails.National_ID_Expiry_Date)){
                        eoiObj.National_ID_Expiry_Date__c = Date.valueOf(combinedWrapper.eoiDetails.National_ID_Expiry_Date);
                    }
                }else if(combinedWrapper.eoiDetails.Resident_Type == 'NON UAE'){
                    if (String.isNotBlank(combinedWrapper.eoiDetails.Passport_Expiry_Date)){
                        eoiObj.Passport_Expiry_Date__c = Date.valueOf(combinedWrapper.eoiDetails.Passport_Expiry_Date);
                    }
                    eoiObj.Passport_No__c = combinedWrapper.eoiDetails.Passport_No;
                }
            }else if(combinedWrapper.eoiDetails.Buyer_Type == 'Company'){
                eoiObj.Representative_First_Name__c = combinedWrapper.eoiDetails.Representative_First_Name;
                eoiObj.Representative_Middle_Name__c = combinedWrapper.eoiDetails.Representative_Middle_Name;
                eoiObj.Representative_Last_Name__c = combinedWrapper.eoiDetails.Representative_Last_Name;
                eoiObj.Company_Name__c = combinedWrapper.eoiDetails.Company_Name;
                eoiObj.Company_Email__c = combinedWrapper.eoiDetails.Company_Email;
                if (String.isNotBlank(combinedWrapper.eoiDetails.Trade_License_Expiry_Date)){
                    eoiObj.Trade_License_Expiry_Date__c = Date.valueOf(combinedWrapper.eoiDetails.Trade_License_Expiry_Date);
                }
                eoiObj.Trade_License_Number__c = combinedWrapper.eoiDetails.Trade_License_Number;
            }
            eoiObj.Deposit_Amount__c = combinedWrapper.eoiDetails.Deposit_Amount;
            eoiObj.Currency__c = combinedWrapper.eoiDetails.Currency_Code;
            eoiObj.Exchange_Rate__c = combinedWrapper.eoiDetails.Exchange_Rate;
            eoiObj.Mode_of_Payment__c = combinedWrapper.eoiDetails.Mode_of_Payment;

            if(combinedWrapper.eoiDetails.Mode_of_Payment == 'Bank Transfer'){
                eoiObj.Bank_Name__c = combinedWrapper.eoiDetails.Bank_Name;
            }else if(combinedWrapper.eoiDetails.Mode_of_Payment == 'Cheque'){
                eoiObj.Cheque__c = combinedWrapper.eoiDetails.Cheque_No;
                if (String.isNotBlank(combinedWrapper.eoiDetails.Cheque_Date)) {
                    eoiObj.Cheque_Date__c = Date.valueOf(combinedWrapper.eoiDetails.Cheque_Date);
                }
                eoiObj.Bank_Name__c = combinedWrapper.eoiDetails.Bank_Name;
            }else if(combinedWrapper.eoiDetails.Mode_of_Payment == 'Credit Card'){
                eoiObj.POS_Terminal_No__c = combinedWrapper.eoiDetails.POS_Terminal_No;
                eoiObj.Autorization_Code__c = combinedWrapper.eoiDetails.Autorization_Code;
            }
            //setting payment status fields if payment details are provided
            if (combinedWrapper.paymentDetails != null){
                eoiObj.Payment_Date__c = System.today();
                eoiObj.Payment_Done__c = true;
                eoiObj.Autorization_Code__c = combinedWrapper.paymentDetails.authorization_code;
                eoiObj.EOI_Payment_Status__c = 'Paid';
            }
            // Deposit amount negative validation - added by Akshay
            if(combinedWrapper.eoiDetails.Deposit_Amount <= 0){
                    result.statusCode = 400;
                    result.isSuccess = false;
                    result.message = 'Deposit Amount must be greater than 0';
                    return result;
            }
            insert eoiObj;
            //processing unit preferences if provided
            if(eoiObj.Id != null && combinedWrapper.eoiDetails.unitPreferenceDetails != null && !combinedWrapper.eoiDetails.unitPreferenceDetails.isEmpty()){
                insertUnitPreferences(combinedWrapper.eoiDetails.unitPreferenceDetails, eoiObj.Id);
            }
            //Processing EOI attachments if provided
            if(eoiObj.Id != null && combinedWrapper.eoiDetails.EOIAttachments != null){
                for(AttachmentWrapper attachment : combinedWrapper.eoiDetails.EOIAttachments){
                    AgencyDetailsUpdateHelper.handleAttachments(attachment.base64, attachment.fileName, attachment.documentType, eoiObj.Id);
                }
            }
            //creating payment receipt if payment details are provided
            if(combinedWrapper.paymentDetails != null){
                Receipt__c newReceipt = new Receipt__c();
                newReceipt.EOI__c = eoiObj.Id;
                newReceipt.Receipt_Amount_Number__c = Decimal.valueOf(combinedWrapper.paymentDetails.amount);
                newReceipt.Mode_of_Payment__c = combinedWrapper.paymentDetails.payment_option;
                newReceipt.Unidentified__c = false;
                newReceipt.Currency__c = combinedWrapper.paymentDetails.Currency_Code;
                newReceipt.Receipt_Date__c = system.today();
                newReceipt.Receipt_Category__c = 'Token Amount';
                newReceipt.Project__c = eoiObj.Project__c;
                newReceipt.Authorization_Code__c = combinedWrapper.paymentDetails.authorization_code;

                 // Receipt amount negative validation - added by Akshay
                if(newReceipt.Receipt_Amount_Number__c <= 0){
                    result.statusCode = 400;
                    result.isSuccess = false;
                    result.message = 'Receipt Amount must be greater than 0';
                    return result;
                }

                try{
                    insert newReceipt;
                    if(newReceipt.Id != null && combinedWrapper.paymentDetails.EOIPaymentAttachments != null){
                        for(AttachmentWrapper attachment : combinedWrapper.paymentDetails.EOIPaymentAttachments){
                            AgencyDetailsUpdateHelper.handleAttachments(attachment.base64, attachment.fileName, attachment.documentType, newReceipt.Id);
                        }
                    }
                }catch(Exception e){
                    result.EOI_Id = eoiObj.Id;
                    result.message = 'EOI created successfully, but payment receipt creation failed: ' + e.getMessage();
                    result.statusCode = 201;
                    result.isSuccess = true;
                    return result;
                }
            }
            result.EOI_Id = eoiObj.Id;
            result.message = combinedWrapper.paymentDetails != null ? 'EOI record with payment created successfully' : 'EOI record created successfully';
            result.isSuccess = true;
            result.statusCode = 200;
        }catch(Exception e){
            result.message = 'Exception: ' + e.getMessage();
            result.statusCode = 500;
            result.isSuccess = false;
        }
        return result;
    }

    public static List<Unit_Preference__c> insertUnitPreferences(List<UnitPreferencesWrapper> unitPrefWrapperList, String recordId){

        List<Unit_Preference__c> listToInsertUnitPref = new List<Unit_Preference__c>();
        if(!unitPrefWrapperList.isEmpty() && unitPrefWrapperList != null && recordId != null){

            for(UnitPreferencesWrapper wrapper: unitPrefWrapperList){
                
                // EOI amount negative validation - added by Akshay
                if(wrapper.EOI_Amount <= 0){
                    throw new IllegalArgumentException('Unit EOI Amount must be greater than 0');
                }

                Unit_Preference__c unit = new Unit_Preference__c();

                unit.Unit_Preference__c = wrapper.Unit_Preference;
                unit.No_Of_Units__c = wrapper.No_Of_Units;
                unit.EOI_Amount__c = wrapper.EOI_Amount;
                unit.EOI__c = recordId;
                listToInsertUnitPref.add(unit);
            }
        }
        if(!listToInsertUnitPref.isEmpty()){
            insert listToInsertUnitPref;
        }
        return listToInsertUnitPref;
    }
    public static Map<Id, List<EoiAPI.UnitPreferencesWrapper>> getUnitPreferences(Set<Id> recordId){
        Map<Id, List<EoiAPI.UnitPreferencesWrapper>> unitPreferenceMap = new Map<Id, List<EoiAPI.UnitPreferencesWrapper>>();
        if(!recordId.isEmpty()){
            List<Unit_Preference__c> unitPrefs = [Select Id,Name,Unit_Preference__c,No_Of_Units__c,EOI_Amount__c,EOI__c From Unit_Preference__c where EOI__c IN:recordId];
            if(!unitPrefs.isEmpty() ){
                for(Unit_Preference__c up: unitPrefs){

                    EoiAPI.UnitPreferencesWrapper wrapper = new EoiAPI.UnitPreferencesWrapper();
                    wrapper.Unit_Id = up.Id;
                    wrapper.Unit_Name = up.Name;
                    wrapper.Unit_Preference = up.Unit_Preference__c;
                    wrapper.No_Of_Units = up.No_Of_Units__c;
                    wrapper.EOI_Amount = up.EOI_Amount__c;
                    wrapper.EOI_Id = up.EOI__c;

                    if(!unitPreferenceMap.containsKey(up.EOI__c)){
                        unitPreferenceMap.put(up.EOI__c, new List<EoiAPI.UnitPreferencesWrapper>());
                    }
                    unitPreferenceMap.get(up.EOI__c).add(wrapper);
                }
            }
        }
        return unitPreferenceMap;
    }

    public static Map<String, Agency_Employee__c> getRepresentativeMap(List<EOI__c> eoiList) {
        Set<String> emailIds = new Set<String>();
        Map<String, Agency_Employee__c> mapOfEmailAndAgents = new Map<String, Agency_Employee__c>();
        for(EOI__c eoi: eoiList) {
            if(!String.isEmpty(eoi.Created_By_App_Email__c)) {
                emailIds.add(eoi.Created_By_App_Email__c);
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
    global class ResponseWrapper {
        global boolean isSuccess;
        global integer statusCode;
        global Integer totalRecords;
        global Integer totalPages;
        global Integer limitToPage;
        global Integer pageNumber;
        global List<eoiInfoWrapper> eoiDetails;
        global List<EOIReceiptWrapper> EOIPaymentReceiptDetails;
        global String message;

        public void setSuccessResponse(Object data, String successMessage){
            this.isSuccess = true;
            this.message = successMessage;
            this.statusCode = 200;

            if(data instanceof List<EOIReceiptWrapper>){
                this.EOIPaymentReceiptDetails = (List<EOIReceiptWrapper>) data;
                this.totalRecords = this.EOIPaymentReceiptDetails.size();
            }else if(data instanceof List<eoiInfoWrapper>){
                this.eoiDetails = (List<eoiInfoWrapper>) data;
                this.totalRecords = this.eoiDetails.size();
            }
        }

        // Error Response Setter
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

            if(data instanceof List<eoiInfoWrapper>){
                this.eoiDetails = (List<eoiInfoWrapper>) data;
            }
        }
        // Dynamically add only non-null fields
        public String toJson(){
            Map<String, Object> responseMap = new Map<String, Object>();
            if(this.isSuccess != null) responseMap.put('isSuccess', this.isSuccess);
            if(this.message != null) responseMap.put('message', this.message);
            if(this.statusCode != null) responseMap.put('statusCode', this.statusCode);
            if(this.TotalRecords != null) responseMap.put('TotalRecords', this.TotalRecords);
            if(this.pageNumber != null) responseMap.put('pageNumber', this.pageNumber);
            if(this.limitToPage != null) responseMap.put('limitToPage', this.limitToPage);
            if(this.totalPages != null) responseMap.put('totalPages', this.totalPages);
            if(this.eoiDetails != null) responseMap.put('eoiDetails', this.eoiDetails);
            if(this.EOIPaymentReceiptDetails != null) responseMap.put('EOIPaymentReceiptDetails', this.EOIPaymentReceiptDetails);
            return JSON.serialize(responseMap);
        }

    }
    global class ResponseResults {
        global integer statusCode     {get; set;}
        global boolean isSuccess      {get; set;}
        global String EOI_Id          {get; set;}
        global String message         {get; set;}

    }
    public class eoiInfoWrapper{

        public string EOI_Id;
        public string EOI_Name;
        public string flyin_required; //Added by Manju
        public String MiddleName;
        public string Created_Date;
        public string Address;
        public string Address_Line;
        public string Agency_Employee;
        public string Agency_Id;
        public string Agency_Name;
        public string Autorization_Code;
        public string Bank_Name;
        public string Booking_Type;
        public string Buyer_Name;
        public string Buyer_Type;
        public string Campaign;
        public string Cheque_No;
        public string Cheque_Date;
        public string City;
        public string Company_Address;
        public string Company_Email;
        public string Company_Name;
        public string Company_Registration_Date;
        public string Company_Registration_No;
        public string Company_Registration_Place;
        public string Country;
        public string Country_Code;
        public String Currency_Code;
        public string Account;
        public String Comment;
        public Decimal Deposit_Amount;
        public string Deposit_Amount_In_Words;
        public string EID_Expiry_Date;
        public string EID_No;
        public string EID_Number;
        public string Email_Address;
        public string Name;
        public string First_Applicant_Address;
        public string First_Name;
        public string Last_Name;
        public string Middle_Name;
        public string Lead;
        public string Mobile;
        public string Mobile_Country_Code;
        public string Mobile_Phone;
        public string Mode_of_Payment;
        public string National_ID_Expiry_Date;
        public string National_ID_Number;
        public string Nationality;
        public String Passport_Expiry_Date;
        public string Passport_No;
        public string Payment_Status;
        public string Postal_Code;
        public string Project_Name;
        public string ProjectId;
        public string Resident_Type;
        public string Risk_Category;
        public string Sales_Manager;
        public string Status;
        public string Title;
        public string Trade_License_Expiry_Date;
        public string Trade_License_Number;
        public string Unit_Preferences;
        public string Agent;
        public string Representative_First_Name;
        public string Representative_Middle_Name;
        public string Representative_Last_Name;
        public string Agent_FirstName;
        public string Agent_LastName;
        public Decimal Exchange_Rate;
        public string POS_Terminal_No;
        public String Transaction_Id;
        public String Transaction_Status;
        public Datetime Transaction_Timestamp;
        public String createdByEmailBA;
        public String leadID;
        public List<AttachmentWrapper> EOIAttachments;
        public List<UnitPreferencesWrapper> unitPreferenceDetails;
        public List<EOIPaymentMiniWrapper> Payment_Receipts;

    }
    public class EOIPaymentMiniWrapper {
        public String Mode_of_Payment;
        public Decimal Sales_Claimed_Amount;
        public String Payment_Mode;
		public String Cheque_Issued_By;
		public String Transaction_Reference;
		public Date Transaction_Date;
		public String ID_of_issuer_PP_EID;
    }

    public class EOIPaymentReceiptWrapper{
        public String Eoi_Id;
        public String amount;
        public String payment_option;
        public String Receipt_Method;
        public String Customer_UnitId;
        public String SalesbookingId;
        public String ProjectId;
        public String Currency_Code;
        public string authorization_code;
        public List<AttachmentWrapper> EOIPaymentAttachments;
    }
    public class UnitPreferencesWrapper {
        public String Unit_Id;
        public String Unit_Name;
        public String Unit_Preference;
        public Decimal No_Of_Units;
        public Decimal EOI_Amount;
        public string EOI_Id;
        public String UnitPrefernces_App;
    }
    public class AttachmentWrapper{
        public String base64;
        public String fileName;
        public String documentType;
        public String recordId;
        public String Mode_of_Payment;
        public Decimal Sales_Claimed_Amount;
        public String Bank_Name;
        public String Cheque_Issued_By;
        public String Transaction_Reference;
        public DateTime Transaction_Date;
        public String ID_of_issuer_PP_EID;
    }

    public class EOIReceiptWrapper{
        public String EOI_Id;
        public String Mode_of_Payment;
        public Decimal Receipt_Amount;
        public String Receipt_Method;
        public DateTime Payment_Date;
        public Boolean Payment_Done;
    }
    //new wrapper class to handle both EOI & createPaymentRecipt request together
    public class CombinedEOIPaymentWrapper{
        public eoiInfoWrapper eoiDetails;
        public EOIPaymentReceiptWrapper paymentDetails;
    }
}