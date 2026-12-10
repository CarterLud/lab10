<%-- As the customer types, the confirm password box turns green when it matches the newPassword box and red
     when it doesn't, with a message under it. Include this after a form with newPassword and confirmPassword
     inputs (register.jsp, editCustomer.jsp). The server still checks it too (checkNewPassword() in profileFields.jsp). --%>
<script>
	(function () {
		var password = document.getElementById('newPassword');
		var confirm = document.getElementById('confirmPassword');
		if (!password || !confirm) return;

		var field = confirm.closest('.field');
		var status = document.createElement('div');   // "Passwords match." or "Passwords do not match."
		status.id = 'confirmPassword-match';
		status.setAttribute('aria-live', 'polite');
		field.appendChild(status);

		function update() {
			// The server's message from the last submit is out of date once they type again
			var serverError = document.getElementById('confirmPassword-error');
			if (serverError) serverError.remove();

			var typed = confirm.value !== '';   // no colour until they start confirming
			var match = typed && confirm.value === password.value;
			field.classList.toggle('has-error', typed && !match);
			field.classList.toggle('is-valid', match);
			status.className = !typed ? '' : match ? 'field-ok' : 'field-error';
			status.textContent = !typed ? '' : match ? 'Passwords match.' : 'Passwords do not match.';

			if (typed && !match) confirm.setAttribute('aria-invalid', 'true');
			else confirm.removeAttribute('aria-invalid');
			confirm.setAttribute('aria-describedby', status.id);
		}

		password.addEventListener('input', update);
		confirm.addEventListener('input', update);
	})();
</script>
