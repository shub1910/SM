public with sharing class AgencyAgreementPdfController {
    public Agency__c agency { get; set; }
    public Agency_Employee__c primaryEmployee { get; set; }
    public String SignatureEmail { get; set; }
    public String getTodayFormatted() {
    return Datetime.newInstance(Date.today(), Time.newInstance(0, 0, 0, 0))
        .format('dd/MM/yyyy');
}

    public AgencyAgreementPdfController(ApexPages.StandardController stdCtrl) {
        Id agencyId = stdCtrl.getId();
        this.SignatureEmail = System.Label.SamanaSignatureEmail;
        try {
            agency = [
                SELECT
                    Name,
                    Agency_Full_Name__c,
                    Trade_License_Number__c,
                    RERA_Number__c,
                    RecordTypeId,
                    RecordType.Name,
                    Role__c,
                    Agency_SubType__c,
                    Company_Email__c,
                    Address_With_Country__c,
                    Authorized_Signatory_Title__c,
                    Passport_Number__c,
                    Nationality__c,
                    Bank_Account_Name__c,
                    Bank_Account_Number__c,
                    Bank_Branch_Name__c,
                    Bank_Currency__c,
                    Bank_Address__c,
                    Bank_City__c,
                    Bank_Country__c,
                    IBAN_Number__c,
                    Beneficiary_Name__c,
                    Company_Telephone_No__c,
                    Only_Country_Code__c,
                    Actual_Contract_Date__c,
                    Company_Phone__c,
                    Authorized_Signatory_First_Name__c,
                    Agency__c.Authorized_Signatory_Last_Name__c,
                    Bank_Name__c,
                    Operating_Unit__c,
                    Related_Entity__r.name
                FROM Agency__c
                WHERE Id = :agencyId
                LIMIT 1
                ];
                List<Agency_Employee__c> employees = [
                    SELECT Id, Signatory_Email__c, Signatory_Mobile__c,Only_Country_Code__c,First_Name__c,Last_Name__c,Role__c,Passport__c
                    FROM Agency_Employee__c
                    WHERE Agent__c = :agencyId
                    ORDER BY CreatedDate ASC
                    LIMIT 1
                ];

                if (!employees.isEmpty()) {
                    primaryEmployee = employees[0];
                }
        } catch (Exception e) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Agency record not found.'));
        }
    }

    public Boolean getIsCorporateReraDubai() {
        return agency != null
            && agency.RecordType != null
            && agency.RecordType.Name == 'Corporate'
            && agency.Agency_SubType__c == 'Real Estate Company - Dubai - (RERA Registered)';
    }

    public Boolean getIsCorporateOtherEmirate() {
        return agency != null
            && agency.RecordType != null
            && agency.RecordType.Name == 'Corporate'
            && agency.Agency_SubType__c == 'Real Estate Company - Other Emirate';
    }

    public Boolean getIsDefaultCorporateTemplate() {
        return agency != null
            && agency.RecordType != null
            && agency.RecordType.Name == 'Corporate'
            && !getIsCorporateReraDubai()
            && !getIsCorporateOtherEmirate();
    }
    public Boolean getIsIndividualUaeResident() {
    return agency != null
        && agency.RecordType != null
        && agency.RecordType.Name == 'Individual'
        && agency.Agency_SubType__c == 'INDIVIDUAL UAE (NATIONAL OR RESIDENT)';
    }

public Boolean getIsIndividualInternational() {
    return agency != null
        && agency.RecordType != null
        && agency.RecordType.Name == 'Individual'
        && agency.Agency_SubType__c == 'INDIVIDUAL INTERNATIONAL';
   }

public Boolean getIsDefaultIndividualTemplate() {
    return agency != null
        && agency.RecordType != null
        && agency.RecordType.Name == 'Individual'
        && !getIsIndividualUaeResident()
        && !getIsIndividualInternational();
  }
}