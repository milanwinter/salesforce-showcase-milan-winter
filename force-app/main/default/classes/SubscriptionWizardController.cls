public with sharing class SubscriptionWizardController {
    public class ModelOption {
        @AuraEnabled
        public Id id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String provider;
        @AuraEnabled
        public String description;
        @AuraEnabled
        public String modelIdentifier;
    }

    public class PlanOption {
        @AuraEnabled
        public Id id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public Decimal price;
        @AuraEnabled
        public Decimal monthlyTokenLimit;
        @AuraEnabled
        public Decimal requestsPerMinute;
        @AuraEnabled
        public String billingPeriod;
        @AuraEnabled
        public String supportTier;
        @AuraEnabled
        public Decimal storageLimitMb;
        @AuraEnabled
        public Decimal maxContextTokens;
    }

    public class LicenseLineItem {
        @AuraEnabled
        public Id id;
        @AuraEnabled
        public String licenseName;
        @AuraEnabled
        public String licenseCode;
        @AuraEnabled
        public String licenseType;
        @AuraEnabled
        public Boolean isRequired;
        @AuraEnabled
        public String requirementNotes;
        @AuraEnabled
        public String minimumTier;
    }

    public class SubscriptionInput {
        @AuraEnabled
        public Id accountId;
        @AuraEnabled
        public Id planId;
        @AuraEnabled
        public Date startDate;
        @AuraEnabled
        public Date endDate;
        @AuraEnabled
        public Boolean autoRenew;
        @AuraEnabled
        public String status;
    }

    @AuraEnabled(cacheable=true)
    public static List<ModelOption> getActiveModels() {
        List<ModelOption> options = new List<ModelOption>();

        for (AI_Model__c model : [
            SELECT Id, Name, Provider__c, Description__c, Model_Identifier__c
            FROM AI_Model__c
            WHERE Status__c = 'Active'
            ORDER BY Name
        ]) {
            ModelOption option = new ModelOption();
            option.id = model.Id;
            option.name = model.Name;
            option.provider = model.Provider__c;
            option.description = model.Description__c;
            option.modelIdentifier = model.Model_Identifier__c;
            options.add(option);
        }

        return options;
    }

    @AuraEnabled(cacheable=true)
    public static List<PlanOption> getPlansForModel(Id modelId) {
        if (modelId == null) {
            return new List<PlanOption>();
        }

        List<PlanOption> options = new List<PlanOption>();

        for (Subscription_Plan__c plan : [
            SELECT
                Id,
                Name,
                Price__c,
                Monthly_Token_Limit__c,
                Requests_Per_Minute__c,
                Billing_Period__c,
                Support_Tier__c,
                Storage_Limit_MB__c,
                Max_Context_Tokens__c
            FROM Subscription_Plan__c
            WHERE AI_Model__c = :modelId AND Is_Active__c = TRUE
            ORDER BY Price__c ASC
        ]) {
            PlanOption option = new PlanOption();
            option.id = plan.Id;
            option.name = plan.Name;
            option.price = plan.Price__c;
            option.monthlyTokenLimit = plan.Monthly_Token_Limit__c;
            option.requestsPerMinute = plan.Requests_Per_Minute__c;
            option.billingPeriod = plan.Billing_Period__c;
            option.supportTier = plan.Support_Tier__c;
            option.storageLimitMb = plan.Storage_Limit_MB__c;
            option.maxContextTokens = plan.Max_Context_Tokens__c;
            options.add(option);
        }

        return options;
    }

    @AuraEnabled(cacheable=true)
    public static List<LicenseLineItem> getLicenseRequirements(Id modelId, String planName, String supportTier) {
        if (modelId == null) {
            return new List<LicenseLineItem>();
        }

        List<LicenseLineItem> lineItems = new List<LicenseLineItem>();

        for (Product_License_Requirement__c requirement : [
            SELECT
                Id,
                Is_Required__c,
                Requirement_Notes__c,
                Minimum_Subscription_Tier__c,
                License__r.Name,
                License__r.License_Code__c,
                License__r.License_Type__c
            FROM Product_License_Requirement__c
            WHERE AI_Model__c = :modelId
            ORDER BY Is_Required__c DESC, License__r.Name ASC
        ]) {
            if (!matchesTier(requirement.Minimum_Subscription_Tier__c, planName, supportTier)) {
                continue;
            }

            LicenseLineItem lineItem = new LicenseLineItem();
            lineItem.id = requirement.Id;
            lineItem.licenseName = requirement.License__r.Name;
            lineItem.licenseCode = requirement.License__r.License_Code__c;
            lineItem.licenseType = requirement.License__r.License_Type__c;
            lineItem.isRequired = requirement.Is_Required__c;
            lineItem.requirementNotes = requirement.Requirement_Notes__c;
            lineItem.minimumTier = requirement.Minimum_Subscription_Tier__c;
            lineItems.add(lineItem);
        }

        return lineItems;
    }

    @AuraEnabled
    public static Id createSubscription(SubscriptionInput input) {
        validateInput(input);

        Customer_Subscription__c subscription = new Customer_Subscription__c(
            Account__c = input.accountId,
            Subscription_Plan__c = input.planId,
            Start_Date__c = input.startDate,
            End_Date__c = input.endDate,
            Auto_Renew__c = input.autoRenew == null ? true : input.autoRenew,
            Status__c = String.isBlank(input.status) ? 'Active' : input.status,
            Tokens_Used_This_Period__c = 0
        );

        insert subscription;
        return subscription.Id;
    }

    @TestVisible
    private static Boolean matchesTier(String minimumTier, String planName, String supportTier) {
        if (String.isBlank(minimumTier)) {
            return true;
        }

        String normalizedMinimum = minimumTier.trim().toLowerCase();
        return normalizedMinimum.equalsIgnoreCase(planName) ||
            normalizedMinimum.equalsIgnoreCase(supportTier);
    }

    private static void validateInput(SubscriptionInput input) {
        if (input == null) {
            throw new AuraHandledException('Subscription details are required.');
        }
        if (input.accountId == null) {
            throw new AuraHandledException('Account is required.');
        }
        if (input.planId == null) {
            throw new AuraHandledException('Subscription plan is required.');
        }
        if (input.startDate == null) {
            throw new AuraHandledException('Start date is required.');
        }
        if (input.endDate != null && input.endDate < input.startDate) {
            throw new AuraHandledException('End date must be on or after the start date.');
        }
    }
}
