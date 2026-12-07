public class AnacityIntegrationWrapper {
        // --- WRAPPER CLASSES ---
    public class SummaryRequestWrapper {
        public String email;
        public String externalId;
    }

    public class PropertySummaryResponse {
        public Integer statusCode;
        public String statusMessage;
        public List<PropertyWrapper> response_data;
    }

    public class PropertyWrapper {
        public String propertyId;
        public String propertyName;
        public String propertyUnitNumber;
        public String bookingId;
        public List<AttachmentWrapper> attachments;
    }

    public class AttachmentWrapper {
        public String name;
        public String imageUrl;
        public String extension;
    }
    // -----------------------

     public class PaymentSummaryRequestWrapper {
        public String propertyId;
        public String bookingId;
    }
     public class AccountWrapper {
        public Id      accountid;
        public String  externalId;
        public String  email;
        public String  phone;
        public String  firstName;
        public String  lastName;
        public String  middleName;
        public String  arabicFirstName;
        public String  arabicLastname;
        public String  addressLine1;
        public String  addressLine2;
        public String  addressLine3;
        public String  addressLine4;
        public String  city;
        public String  countryOfResidence;
        public String  country;
        public Date    DOB;
        public String  passport;
        public Date    passportIssueDate;
        public Date    passportExpiryDate;
        public String  passportIssuePlace;
        public String  emiratesId;
        public Date    emiratesIdExpiryDate;
        public Date    emiratesIdIssueDate;
        public String  emiratesidIssuePlace;
        public String  tradeLicenseNumber;
        public Date    tradeLicenseExpiryDate;
        public String  tradeLicenseIssueCountry;
    }

    public class SalesBookingWrapper {
        public Id      salesBookingId;
        public String  salesBookingName;
        public Id      inventoryId;
        public String  inventoryName;
        public Id      projectId;
        public String  projectName;
        public String  customerUnitId;
        public String  customerUnitName;
        public List<AttachmentWrapper> attachments;
        public List<AccountWrapper> Accounts;
    }

    public class SalesBookingResponseWrapper {
        public Boolean success;
        public Integer total;
        public List<SalesBookingWrapper> records;
    }
}