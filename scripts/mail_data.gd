## Emails for the Email app. Everyone and every company here is made up.
##   kind "phish": a trap. These now arrive as Helpdesk tickets (see Game.spawn_ticket), not emails.
##   kind "friend": your friend asks you to play the arcade game. Its button starts it.
##   kind "work":  a normal company email. Its button is safe.
##   tell: what gives the phishing away (shown after you report or click it).
extends RefCounted

const MANAGER_NAME := "Leyla Huseynova (IT Manager)"
const MANAGER_ADDR := "leyla.huseynova@nimbus-corp.com"

const PHISH := [
	{
		"from_name": "CloudBoost Pro", "from_addr": "deals@cloudboost-pro.biz",
		"subject": "Upgrade ALL Nimbus servers in ONE click (90% off today only!)",
		"body": "Dear IT Team,\n\nYour servers are SLOW. Our CloudBoost Pro service makes them 10x faster.\nNo contract, no questions. Just one click and we bill your company card automatically.\n\nOffer ends in 15 minutes!",
		"button": "Buy now with one click",
		"tell": "Never buy services from an email offer. Purchases go through the procurement team, and nobody bills a company card from one click.",
	},
	{
		"from_name": "Nimbus Security", "from_addr": "security@nimbus-corp-security.com",
		"subject": "Your password expires in 1 hour",
		"body": "Hello,\n\nYour Nimbus password will expire in 1 hour. To keep your account, confirm your current password on the page below.\n\nNimbus IT Security Team",
		"button": "Keep my password",
		"tell": "The sender is nimbus-corp-security.com, not nimbus-corp.com. Real IT never asks for your current password.",
	},
	{
		"from_name": "Mail Administrator", "from_addr": "admin@mail-nimbus.net",
		"subject": "Mailbox 99% full: messages will be deleted",
		"body": "Your mailbox is almost full. New messages will be REJECTED and old messages DELETED tonight.\n\nClick below to get 50 GB free storage now.",
		"button": "Increase my storage",
		"tell": "mail-nimbus.net is not our domain, and the scary deadline is there to rush you.",
	},
	{
		"from_name": "Arif Mammadov (CEO)", "from_addr": "ceo.arif.mammadov@quickmail.example",
		"subject": "Quick favour - are you at your desk?",
		"body": "Hi,\n\nI'm in a meeting and can't talk. I need you to buy 5 gift cards for a client right away. Keep this between us, I'll pay you back today.\n\nArif\nSent from my phone",
		"button": "Reply: OK, I'll buy them",
		"tell": "A CEO writing from a free mail address, asking for gift cards in secret, is a classic scam. Always check by phone.",
	},
	{
		"from_name": "PaySafe Invoices", "from_addr": "billing@paysafe-invoices.co",
		"subject": "OVERDUE invoice #88213 - legal action in 24h",
		"body": "Your company has an unpaid invoice of 4,950.00.\nOpen the attached file to see the details and avoid legal action.\n\nAttachment: invoice_88213.zip",
		"button": "Open invoice_88213.zip",
		"tell": "Unexpected invoices with a zip file attached often hide malware. Finance handles invoices, not IT.",
	},
	{
		"from_name": "Nimbus Rewards", "from_addr": "rewards@nimbus-rewards.win",
		"subject": "Congratulations! You won a free laptop",
		"body": "You are our employee of the month!\nClaim your free laptop now. Just enter your login details to confirm it's you.",
		"button": "Claim my laptop",
		"tell": "Free prizes that ask for your login are always fake. .win is not a Nimbus Corp domain.",
	},
	{
		"from_name": "DocuShare", "from_addr": "no-reply@docushare-files.info",
		"subject": "Farid shared a document with you: Salaries_2027.xlsx",
		"body": "Farid (Mid) shared a file with you.\n\nSalaries_2027.xlsx\n\nSign in with your Nimbus account to view it.",
		"button": "Sign in to view",
		"tell": "Our team shares files inside Nimbus Workspace, not through an outside site. The juicy file name is bait.",
	},
]

const WORK := [
	{
		"from_name": "Nimbus HR", "from_addr": "hr@nimbus-corp.com",
		"subject": "Team lunch on Friday",
		"body": "Hi all,\n\nWe're having a team lunch this Friday at 13:00 in the big meeting room. Vegetarian options included.\n\nNimbus HR",
		"button": "Add to my calendar",
	},
	{
		"from_name": "IT News", "from_addr": "it-news@nimbus-corp.com",
		"subject": "Planned maintenance on Saturday night",
		"body": "Hello,\n\nThe Charts servers will be updated on Saturday from 22:00 to 23:00. You don't need to do anything.\n\nIT Operations",
		"button": "",
	},
	{
		"from_name": "Farid (Mid)", "from_addr": "farid.mid@nimbus-corp.com",
		"subject": "Tip: check the sender first",
		"body": "Hey,\n\nSmall tip from me: before you create an account, look at who sent the request. Real ones come from HR (hr@nimbus-corp.com). Anything else, report it.\n\nFarid",
		"button": "",
	},
	{
		"from_name": "Facilities", "from_addr": "facilities@nimbus-corp.com",
		"subject": "Coffee machine on floor 3 is fixed",
		"body": "Good news: the coffee machine on floor 3 works again. Please don't put tea bags in the milk tank.\n\nFacilities",
		"button": "",
	},
]

## A friend from the Support team inviting you to the arcade game on the desktop.
const FRIEND := [
	{
		"from_name": "Kamran (Support)", "from_addr": "kamran.aliyev@nimbus-corp.com",
		"subject": "Take a break? Let's play",
		"body": "Bro, take a break, it's been crazy today.\nOne round of Byte Chase? I'm online now. Loser buys the tea!\n\nKamran",
		"button": "Play with Kamran",
	},
	{
		"from_name": "Kamran (Support)", "from_addr": "kamran.aliyev@nimbus-corp.com",
		"subject": "Rematch??",
		"body": "Last time was luck. Rematch in Byte Chase, right now. I'm waiting in the game.\n\nKamran",
		"button": "Play with Kamran",
	},
	{
		"from_name": "Kamran (Support)", "from_addr": "kamran.aliyev@nimbus-corp.com",
		"subject": "5 minute break",
		"body": "My queue is empty, yours? Quick game of Byte Chase before the next wave of tickets?\n\nKamran",
		"button": "Play with Kamran",
	},
]

## Messages from your manager, sent when something happens.
const MANAGER := {
	"welcome": {
		"subject": "Welcome to your shift",
		"body": "Hi,\n\nWelcome to the helpdesk! Two things:\n1. Tickets come in the Helpdesk app. Send the auto-reply quickly, then solve them.\n2. Some tickets are phishing or fake requests. Check the sender: if it's not nimbus-corp.com (or HR for accounts), press Report fake. Never click their buttons.\n\nGood luck!\nLeyla",
	},
	"incident": {
		"subject": "About today's security incident",
		"body": "Hi,\n\nSecurity told me about an incident from your desk today. It happens, but please slow down and check the sender before you act.\n\nLeyla",
	},
	"good_catch": {
		"subject": "Nice catch!",
		"body": "Hi,\n\nSecurity says you reported a fake request. That's exactly what we need. Keep it up!\n\nLeyla",
	},
}
