#!/bin/bash

SERVER="hello@demomailtrap.com"
PORT="587"
FROM="parspackmail@gmail.com"
USERNAME=$FROM
PASS="dF1-sA7-hI0_xN8_"
TO="aam.mirzaei@gmail.com"
name="hello"
# Use swaks if available
curl --location --request POST \
'https://send.api.mailtrap.io/api/send' \
--header 'Authorization: Bearer 4483629f6884edbce8886d3341ff86cb' \
--header 'Content-Type: application/json' \
--data-raw '{"from":{"email":"hello@demomailtrap.co","name":"Mailtrap Test"},"to":[{"email":"aam.mirzaei@gmail.com"}],"subject":"پیام از ربات ایکیا","text":"با موفقیت سایت بروز رسانی شد http://makerslab.ir/$name","category":"Integration Test"}'

    #     $mail->Host = 'mail.makerslab.ir';
    #     $mail->SMTPSecure = 'none';
    #     $mail->Port = 586;
    #     $mail->SMTPDebug = 0;
    #     $mail->SMTPAuth = true;
    #     $mail->Username = 'parspackmail@gmail.com';
    #     $mail->Password = 'dF1-sA7-hI0_xN8_';
    #     $mail->From = "syncobot@makerslab.ir'";
    #     $mail->FromName = "SyncoBot";
    #     $mail->addAddress("aam.mirzaei@gmail.com", "Developer Account");
    #     $mail->addAddress('Mobeilikea@gmail.com', 'Client account');
    #     $mail->Subject = "ایمیل ارسالی ار ربات ایکیا";
    #     $mail->Body = '<i>محصولات بروزرسانی شدند</i> <a href="http://makerslab.ir/$name"</a>';
    #     $mail->setLanguage("fa");
    # 4483629f6884edbce8886d3341ff86cb