import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ticket_model.dart';
import '../models/event_model.dart';
import '../models/user_model.dart';

/// Service to handle email sending functionality
/// 
/// IMPLEMENTATION NOTE:
/// This service requires backend implementation. Choose one of the following options:
/// 
/// Option 1: Firebase Extensions (Recommended for production)
/// - Install "Trigger Email" extension from Firebase Console
/// - Configure with your email provider (SendGrid, Mailgun, etc.)
/// - This service will write to a Firestore collection that triggers the extension
/// 
/// Option 2: Firebase Cloud Functions
/// - Create a Cloud Function that sends emails using nodemailer or similar
/// - This service will call the Cloud Function via Firebase Functions
/// 
/// Option 3: Third-party API (e.g., SendGrid, Mailgun)
/// - Add API key to environment variables
/// - Use HTTP requests to send emails directly from the app
class EmailService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Send ticket confirmation email to user
  /// 
  /// This method writes to the 'mail' collection which is monitored by
  /// Firebase Email Extension or Cloud Function
  Future<void> sendTicketEmail({
    required TicketModel ticket,
    required EventModel event,
    required UserModel user,
  }) async {
    try {
      // Prepare email data
      final emailData = {
        'to': [user.email],
        'message': {
          'subject': 'Your Ticket for ${event.title}',
          'html': _buildTicketEmailHtml(ticket, event, user),
          'text': _buildTicketEmailText(ticket, event, user),
        },
        'createdAt': FieldValue.serverTimestamp(),
        'delivery': {
          'startTime': FieldValue.serverTimestamp(),
          'state': 'PENDING',
        },
      };

      // Write to 'mail' collection (monitored by Firebase Email Extension)
      // If using Firebase Extension, install "Trigger Email" extension first
      await _firestore.collection('mail').add(emailData);

      // Alternative: If using Cloud Functions, uncomment below:
      // final callable = FirebaseFunctions.instance.httpsCallable('sendTicketEmail');
      // await callable.call({
      //   'ticketId': ticket.id,
      //   'eventId': event.id,
      //   'userId': user.uid,
      // });

    } catch (e) {
      // Log error but don't throw - email is not critical for ticket creation
      print('Failed to send ticket email: $e');
      // You might want to add this to a retry queue in production
    }
  }

  /// Send ticket reminder email before event
  Future<void> sendEventReminderEmail({
    required TicketModel ticket,
    required EventModel event,
    required UserModel user,
  }) async {
    try {
      final emailData = {
        'to': [user.email],
        'message': {
          'subject': 'Reminder: ${event.title} is coming soon!',
          'html': _buildReminderEmailHtml(ticket, event, user),
          'text': _buildReminderEmailText(ticket, event, user),
        },
        'createdAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('mail').add(emailData);
    } catch (e) {
      print('Failed to send reminder email: $e');
    }
  }

  /// Build HTML email for ticket
  String _buildTicketEmailHtml(TicketModel ticket, EventModel event, UserModel user) {
    return '''
    <!DOCTYPE html>
    <html>
    <head>
      <style>
        body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; }
        .container { max-width: 600px; margin: 0 auto; padding: 20px; }
        .header { background-color: #6C63FF; color: white; padding: 20px; text-align: center; border-radius: 8px 8px 0 0; }
        .content { background-color: #f9f9f9; padding: 30px; border-radius: 0 0 8px 8px; }
        .ticket-info { background-color: white; padding: 20px; border-radius: 8px; margin: 20px 0; }
        .info-row { display: flex; justify-content: space-between; padding: 10px 0; border-bottom: 1px solid #eee; }
        .qr-code { text-align: center; padding: 20px; }
        .footer { text-align: center; padding: 20px; color: #666; font-size: 12px; }
        .button { background-color: #6C63FF; color: white; padding: 12px 30px; text-decoration: none; border-radius: 5px; display: inline-block; margin: 10px 0; }
      </style>
    </head>
    <body>
      <div class="container">
        <div class="header">
          <h1>🎉 Your Event Ticket</h1>
        </div>
        <div class="content">
          <p>Hi ${user.name},</p>
          <p>Thank you for registering! Here are your ticket details:</p>
          
          <div class="ticket-info">
            <h2>${event.title}</h2>
            <div class="info-row">
              <span><strong>📅 Date:</strong></span>
              <span>${_formatDateTime(event.startDate)}</span>
            </div>
            <div class="info-row">
              <span><strong>📍 Venue:</strong></span>
              <span>${event.venue}</span>
            </div>
            <div class="info-row">
              <span><strong>🎫 Ticket ID:</strong></span>
              <span>${ticket.id}</span>
            </div>
            <div class="info-row">
              <span><strong>💰 Price:</strong></span>
              <span>Rs. ${ticket.price.toStringAsFixed(2)}</span>
            </div>
            <div class="info-row">
              <span><strong>✅ Status:</strong></span>
              <span>${ticket.status.toString().split('.').last.toUpperCase()}</span>
            </div>
          </div>

          <div class="qr-code">
            <p><strong>Show this QR code at the event entrance:</strong></p>
            <p style="font-family: monospace; font-size: 18px; background-color: #eee; padding: 15px; border-radius: 5px; word-break: break-all;">
              ${ticket.qrCode}
            </p>
            <p style="color: #666; font-size: 12px;">
              Note: You can also view your QR code in the Eventify app
            </p>
          </div>

          <p><strong>Important:</strong></p>
          <ul>
            <li>Please arrive 15 minutes before the event starts</li>
            <li>Keep this email or have the QR code ready on your phone</li>
            <li>Contact the organizer if you have any questions</li>
          </ul>
        </div>
        <div class="footer">
          <p>Eventify - Campus Event Manager</p>
          <p>This is an automated email. Please do not reply.</p>
        </div>
      </div>
    </body>
    </html>
    ''';
  }

  /// Build plain text email for ticket
  String _buildTicketEmailText(TicketModel ticket, EventModel event, UserModel user) {
    return '''
Hi ${user.name},

Thank you for registering for ${event.title}!

Event Details:
- Date: ${_formatDateTime(event.startDate)}
- Venue: ${event.venue}
- Ticket ID: ${ticket.id}
- Price: Rs. ${ticket.price.toStringAsFixed(2)}
- Status: ${ticket.status.toString().split('.').last.toUpperCase()}

Your QR Code: ${ticket.qrCode}

Please show this QR code at the event entrance.

Important:
- Arrive 15 minutes before the event starts
- Keep this email or have the QR code ready on your phone
- Contact the organizer if you have any questions

Best regards,
Eventify Team
    ''';
  }

  /// Build HTML email for event reminder
  String _buildReminderEmailHtml(TicketModel ticket, EventModel event, UserModel user) {
    return '''
    <!DOCTYPE html>
    <html>
    <head>
      <style>
        body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; }
        .container { max-width: 600px; margin: 0 auto; padding: 20px; }
        .header { background-color: #FF6B6B; color: white; padding: 20px; text-align: center; border-radius: 8px 8px 0 0; }
        .content { background-color: #f9f9f9; padding: 30px; border-radius: 0 0 8px 8px; }
      </style>
    </head>
    <body>
      <div class="container">
        <div class="header">
          <h1>⏰ Event Reminder</h1>
        </div>
        <div class="content">
          <p>Hi ${user.name},</p>
          <p><strong>${event.title}</strong> is coming soon!</p>
          <p>📅 Date: ${_formatDateTime(event.startDate)}</p>
          <p>📍 Venue: ${event.venue}</p>
          <p>Don't forget to bring your ticket QR code!</p>
        </div>
      </div>
    </body>
    </html>
    ''';
  }

  /// Build plain text email for reminder
  String _buildReminderEmailText(TicketModel ticket, EventModel event, UserModel user) {
    return '''
Hi ${user.name},

Reminder: ${event.title} is coming soon!

Date: ${_formatDateTime(event.startDate)}
Venue: ${event.venue}

Don't forget to bring your ticket QR code!

Best regards,
Eventify Team
    ''';
  }

  /// Format DateTime for email
  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
