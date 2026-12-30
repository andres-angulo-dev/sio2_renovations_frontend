// Is called by ContactScreen via the function that calls SuccessPopopComponent and use the model from ContactFormRequestModel and files
import 'package:flutter/material.dart';
import '../api/contact_form_api.dart';
import '../data/contact_form_messages_data.dart';
import '../widgets/files_picker_widget.dart';
import '../models/contact_form_request_model.dart';

class ContactFormService {
  static Future<void> submitContactForm({
    required GlobalKey<FormState> formKey,
    TextEditingController? requestTypeController,                
    required TextEditingController lastNameController,
    required TextEditingController firstNameController,
    required TextEditingController companyController,
    required TextEditingController emailController,
    required TextEditingController phoneController,
    List<String>? typeWork,               
    TextEditingController? startDateController,                    
    TextEditingController? addressController,                     
    List<PickedFile>? files,
    required TextEditingController messageController,
    required Function(bool) setIsSending, // Manages the loading state in the UI (e.g. disabling the button, showing a loading indicator)
    required Function(bool) setMessageSendingValidated, // Give the information if the message was sent (true/false) to the parent
    required ValueChanged<String> onError, // Give the parent the reason to show the visitor when the message was not sent
  }) async {

    // If form fields invalid, stop sending. Reset loading state and abort
    if (!formKey.currentState!.validate()) {
      setIsSending(false);
      onError(ContactFormMessages.sendingFailed); // Never leave the popup waiting for an answer
      return;
    }

    final request = ContactFormRequestModel(
      requestType: requestTypeController?.text.isEmpty ?? true ? null : requestTypeController!.text,
      firstName: firstNameController.text,
      lastName: lastNameController.text,
      company: companyController.text,
      email: emailController.text,
      phone: phoneController.text,
      typeWork: typeWork,
      startDate: startDateController?.text.isEmpty ?? true ? null : startDateController!.text,
      address: addressController?.text.isEmpty ?? true ? null : addressController!.text,
      message: messageController.text,
      files: files,
    );

    try {
      // Send the request to the API: it completes only if the server accepted the message
      await ContactFormApi.send(request);

      // Tell the parent to display the success animation in SuccessPopupComponent
      setMessageSendingValidated(true);
    } on ContactFormException catch (error) {
      onError(error.message);
    } finally {
      setIsSending(false); // Always reset loading state at the end. End the loading state in the UI that comes from the beginning of the captcha in MyCaptchaWidget
    }
  }
}

