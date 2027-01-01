/*
 * Minimal Android GTK app for the soft-keyboard regression.
 *
 * Focus entry calls gtk_widget_grab_focus on the GtkEntry, the same
 * path Argus uses after a search toggle or Enter IP address.
 * The entry can also be tapped directly.
 *
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */

#include <gtk/gtk.h>

static void
on_focus_clicked (GtkButton *button, gpointer data)
{
	gtk_widget_grab_focus (GTK_WIDGET (data));
}

static void
activate (GtkApplication *app, gpointer data)
{
	GtkWidget *window;
	GtkWidget *box;
	GtkWidget *entry;
	GtkWidget *button;

	window = gtk_application_window_new (app);
	gtk_window_set_title (GTK_WINDOW (window), "IME focus");
	gtk_window_set_default_size (GTK_WINDOW (window), 360, 240);

	box = gtk_box_new (GTK_ORIENTATION_VERTICAL, 12);
	gtk_widget_set_margin_top (box, 24);
	gtk_widget_set_margin_bottom (box, 24);
	gtk_widget_set_margin_start (box, 24);
	gtk_widget_set_margin_end (box, 24);

	button = gtk_button_new_with_label ("Focus entry");
	entry = gtk_entry_new ();
	gtk_editable_set_text (GTK_EDITABLE (entry), "text");
	g_signal_connect (button, "clicked", G_CALLBACK (on_focus_clicked), entry);

	gtk_box_append (GTK_BOX (box), button);
	gtk_box_append (GTK_BOX (box), entry);
	gtk_window_set_child (GTK_WINDOW (window), box);
	gtk_window_present (GTK_WINDOW (window));
}

int
main (int argc, char **argv)
{
	GtkApplication *app;
	int status;

	app = gtk_application_new ("org.gtk.ImeFocus", G_APPLICATION_DEFAULT_FLAGS);
	g_signal_connect (app, "activate", G_CALLBACK (activate), NULL);
	status = g_application_run (G_APPLICATION (app), argc, argv);
	g_object_unref (app);
	return status;
}
